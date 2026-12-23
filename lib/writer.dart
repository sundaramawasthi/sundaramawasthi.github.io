// The writing box used across the autobiography: speak, highlight, comment, quote, undo and erase.
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/material.dart';

import 'admin.dart';
import 'marks.dart';
import 'ui.dart';

// ---------------------------------------------------------------- Browser speech recognition

extension type _Alternative._(JSObject _) implements JSObject {
  external String get transcript;
}
extension type _Result._(JSObject _) implements JSObject {
  external bool get isFinal;
  external _Alternative item(int i);
}
extension type _Results._(JSObject _) implements JSObject {
  external int get length;
  external _Result item(int i);
}
extension type _SpeechEvent._(JSObject _) implements JSObject {
  external int get resultIndex;
  external _Results get results;
  external String get error;
}
extension type _Recognition._(JSObject _) implements JSObject {
  external set lang(String v);
  external set continuous(bool v);
  external set interimResults(bool v);
  external set onresult(JSFunction? f);
  external set onerror(JSFunction? f);
  external set onend(JSFunction? f);
  external void start();
  external void abort();
}

JSFunction? get _speechClass => (globalContext['SpeechRecognition'] ?? globalContext['webkitSpeechRecognition']) as JSFunction?;

/// Listens until stopped. Only one box can listen at a time.
class _Dictation {
  static _Dictation? _active;
  final void Function(String) onWords;
  final void Function(String? problem) onStop;
  _Recognition? _rec;
  _Dictation(this.onWords, this.onStop);

  void start(String lang) {
    _active?.stop();
    final speech = _speechClass;
    if (speech == null) {
      onStop('This browser cannot turn speech into text. Please use Chrome or Edge.');
      return;
    }
    _active = this;
    final rec = _rec = speech.callAsConstructor<JSObject>() as _Recognition;
    rec.lang = lang;
    rec.continuous = false; // one sentence at a time, then listen again (avoids repeated words on phones)
    rec.interimResults = false;
    rec.onresult = ((_SpeechEvent e) {
      for (var i = e.resultIndex; i < e.results.length; i++) {
        final r = e.results.item(i);
        if (r.isFinal) onWords(r.item(0).transcript);
      }
    }).toJS;
    rec.onerror = ((_SpeechEvent e) {
      if (e.error == 'no-speech' || e.error == 'aborted') return;
      stop(switch (e.error) {
        'not-allowed' || 'service-not-allowed' => 'The microphone is blocked. Allow it from the icon beside the web address, then try again.',
        'audio-capture' => 'No microphone was found.',
        'network' => 'Speaking needs an internet connection.',
        _ => 'Speech stopped: ${e.error}',
      });
    }).toJS;
    rec.onend = (() {
      if (_active == this) _listen();
    }).toJS;
    _listen();
  }

  void _listen() {
    try {
      _rec?.start();
    } catch (_) {
      stop('Could not start listening. Please try again.');
    }
  }

  void stop([String? problem]) {
    if (_active == this) _active = null;
    final rec = _rec;
    if (rec == null) return;
    _rec = null;
    rec.onresult = null;
    rec.onerror = null;
    rec.onend = null;
    rec.abort();
    onStop(problem);
  }
}

// ---------------------------------------------------------------- Writing box

class Writer extends StatefulWidget {
  final MarkedController controller;
  final String label;
  final int lines;
  const Writer({super.key, required this.controller, required this.label, this.lines = 4});
  @override
  State<Writer> createState() => _WriterState();
}

class _WriterState extends State<Writer> {
  static String _lang = 'en-IN';
  final _undo = UndoHistoryController();
  late final _speech = _Dictation(
    (words) => widget.controller.addSpoken(words),
    (problem) {
      if (!mounted) return;
      setState(() => _listening = false);
      if (problem != null) snack(context, problem);
    },
  );
  bool _listening = false;

  @override
  void deactivate() {
    // Leaving the page switches the microphone off.
    if (_listening) {
      _listening = false;
      final s = _speech;
      WidgetsBinding.instance.addPostFrameCallback((_) => s.stop());
    }
    super.deactivate();
  }

  @override
  void dispose() {
    _undo.dispose();
    super.dispose();
  }

  void _speak() {
    if (_listening) {
      _speech.stop();
    } else {
      setState(() => _listening = true);
      _speech.start(_lang);
    }
  }

  Future<List<String>?> _ask(String title, List<String> labels, {String first = ''}) async {
    final values = [first, for (var i = 1; i < labels.length; i++) ''];
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: 420,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            for (var i = 0; i < labels.length; i++)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: TextFormField(
                  initialValue: values[i],
                  autofocus: i == 0,
                  minLines: 1,
                  maxLines: i == 0 ? 5 : 1,
                  decoration: InputDecoration(labelText: labels[i], border: const OutlineInputBorder()),
                  onChanged: (v) => values[i] = v,
                ),
              ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Add')),
        ],
      ),
    );
    return ok == true && values.first.trim().isNotEmpty ? values : null;
  }

  Future<void> _erase() async {
    final c = widget.controller;
    if (c.hasSelection) {
      c.put('');
    } else if (c.text.isNotEmpty && await confirm(context, 'Erase everything in this box? You can still press Undo.')) {
      c.value = const TextEditingValue(selection: TextSelection.collapsed(offset: 0));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final c = widget.controller;
    Widget tool(IconData icon, String label, VoidCallback? onPressed) => TextButton.icon(onPressed: onPressed, icon: Icon(icon, size: 18), label: Text(label));
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Counts as part of the text box, so pressing a tool keeps the selected words.
        TextFieldTapRegion(
          child: Wrap(spacing: 2, crossAxisAlignment: WrapCrossAlignment.center, children: [
            FilledButton.tonalIcon(
              style: _listening ? FilledButton.styleFrom(backgroundColor: cs.error, foregroundColor: cs.onError) : null,
              onPressed: _speak,
              icon: Icon(_listening ? Icons.stop : Icons.mic, size: 18),
              label: Text(_listening ? 'Stop' : 'Speak'),
            ),
            TextButton(
              onPressed: _listening ? null : () => setState(() => _lang = _lang == 'en-IN' ? 'hi-IN' : 'en-IN'),
              child: Text(_lang == 'en-IN' ? 'English' : 'हिन्दी'),
            ),
            tool(Icons.highlight, 'Highlight', () => c.hasSelection ? c.toggleHighlight() : snack(context, 'Select some words first, then press Highlight.')),
            tool(Icons.format_quote, 'Quote', () async {
              final v = await _ask('Add a quote', ['Quote', 'Who said it (optional)']);
              if (v != null) c.addQuote(v[0], v[1]);
            }),
            tool(Icons.comment_outlined, 'Comment', () async {
              final v = await _ask('Add a comment', ['Your comment']);
              if (v != null) c.addComment(v[0]);
            }),
            ValueListenableBuilder<UndoHistoryValue>(
              valueListenable: _undo,
              builder: (_, v, __) => tool(Icons.undo, 'Undo', v.canUndo ? _undo.undo : null),
            ),
            tool(Icons.backspace_outlined, 'Erase', _erase),
          ]),
        ),
        const SizedBox(height: 6),
        if (_listening)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text('Listening… speak now. Your words appear after each sentence.', style: TextStyle(color: cs.error)),
          ),
        TextField(
          key: PageStorageKey('box ${widget.label}'), // own key, or it clashes with the card's saved open/closed state
          controller: c,
          undoController: _undo,
          minLines: widget.lines,
          maxLines: widget.lines + 10,
          decoration: InputDecoration(labelText: widget.label, border: const OutlineInputBorder(), alignLabelWithHint: true),
        ),
      ]),
    );
  }
}
