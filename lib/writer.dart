// The writing box used across the autobiography: speak, highlight, comment, quote, undo and erase.
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:web/web.dart' as web;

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
  final void Function(String) onGhost; // words heard so far, still changing
  final void Function(String) onWords; // finished words
  final void Function(String? problem) onStop;
  _Recognition? _rec;
  String _heard = '';
  _Dictation(this.onGhost, this.onWords, this.onStop);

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
    rec.interimResults = true; // gives the words while they are being spoken
    rec.onresult = ((_SpeechEvent e) {
      var text = '';
      for (var i = 0; i < e.results.length; i++) {
        final part = e.results.item(i).item(0).transcript.trim();
        // Some phones repeat the whole sentence in each part, so take the longer one.
        text = part.startsWith(text) ? part : '$text $part';
      }
      _heard = text;
      onGhost(text);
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
      _keep();
      if (_active == this) _listen();
    }).toJS;
    _listen();
  }

  /// Moves the ghost words into the writing.
  void _keep() {
    final words = _heard.trim();
    _heard = '';
    if (words.isEmpty) return;
    onWords(words);
  }

  void _listen() {
    try {
      _rec?.start();
    } catch (_) {
      stop('Could not start listening. Please try again.');
    }
  }

  void stop([String? problem]) {
    if (close()) onStop(problem);
  }

  /// Switches the microphone off and keeps the words heard so far.
  bool close() {
    if (_active == this) _active = null;
    final rec = _rec;
    if (rec == null) return false;
    _rec = null;
    rec.onresult = null;
    rec.onerror = null;
    rec.onend = null;
    rec.abort();
    _keep();
    return true;
  }
}

/// Call before saving, so that the last spoken words are included.
void stopSpeaking() => _Dictation._active?.stop();

/// Uses the whole screen where the browser allows it (iPhones do not).
void setBrowserFullScreen(bool on) {
  try {
    if (on && web.document.fullscreenElement == null) {
      web.document.documentElement!.requestFullscreen().toDart.then((_) {}, onError: (_) {});
    } else if (!on && web.document.fullscreenElement != null) {
      web.document.exitFullscreen().toDart.then((_) {}, onError: (_) {});
    }
  } catch (_) {}
}

// ---------------------------------------------------------------- Full page writing

/// Opens the writing on one big sheet of paper. True when the action button was pressed.
Future<bool> openFullPage(
  BuildContext context, {
  required MarkedController controller,
  required String title,
  required String action,
  ValueListenable<String>? status,
  Future<bool> Function()? onAction,
  bool askBeforeClosing = false,
}) async {
  final start = controller.text;
  final theme = ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF6B2D1A)));
  final done = await Navigator.push<bool>(
    context,
    MaterialPageRoute<bool>(
      fullscreenDialog: true,
      builder: (_) => Theme(
        data: theme,
        child: Builder(
          builder: (ctx) => PopScope(
            canPop: !askBeforeClosing,
            onPopInvokedWithResult: (didPop, _) async {
              if (didPop) return;
              stopSpeaking();
              if (controller.text == start || await confirm(ctx, 'Close without saving your changes?')) {
                if (ctx.mounted) Navigator.pop(ctx, false);
              }
            },
            child: Scaffold(
              backgroundColor: const Color(0xFFE4DED3),
              appBar: AppBar(
                backgroundColor: const Color(0xFFF6F1E7),
                title: Text(title, overflow: TextOverflow.ellipsis),
                actions: [
                  IconButton(
                    tooltip: 'Full screen',
                    icon: const Icon(Icons.fullscreen),
                    onPressed: () => setBrowserFullScreen(web.document.fullscreenElement == null),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: FilledButton(
                      onPressed: () async {
                        stopSpeaking();
                        if ((onAction == null || await onAction()) && ctx.mounted) Navigator.pop(ctx, true);
                      },
                      child: Text(action),
                    ),
                  ),
                ],
              ),
              body: Column(children: [
                Expanded(child: Writer(controller: controller, label: 'Start writing here…', page: true)),
                Padding(
                  padding: const EdgeInsets.all(6),
                  child: Wrap(spacing: 20, children: [
                    ValueListenableBuilder<TextEditingValue>(
                      valueListenable: controller,
                      builder: (_, v, __) => Text('${RegExp(r'\S+').allMatches(plainMarks(v.text)).length} words'),
                    ),
                    if (status != null) ValueListenableBuilder<String>(valueListenable: status, builder: (_, v, __) => Text(v)),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      ),
    ),
  );
  return done == true;
}

// ---------------------------------------------------------------- Writing box

class Writer extends StatefulWidget {
  final MarkedController controller;
  final String label;
  final int lines;
  final bool page; // true: one big sheet of paper instead of a box
  final VoidCallback? onFullPage;
  const Writer({super.key, required this.controller, required this.label, this.lines = 4, this.page = false, this.onFullPage});
  @override
  State<Writer> createState() => _WriterState();
}

class _WriterState extends State<Writer> {
  static String _lang = 'en-IN';
  final _undo = UndoHistoryController();
  late final _speech = _Dictation(
    (words) => setState(() => _ghost = words),
    (words) {
      _ghost = '';
      widget.controller.addSpoken(words);
      if (!_closing) setState(() {});
    },
    (problem) {
      if (!mounted) return;
      setState(() {
        _listening = false;
        _ghost = '';
      });
      if (problem != null) snack(context, problem);
    },
  );
  bool _listening = false, _closing = false;
  String _ghost = '';

  @override
  void dispose() {
    _closing = true;
    if (_listening) _speech.close(); // leaving the page switches the microphone off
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
    // Counts as part of the text box, so pressing a tool keeps the selected words.
    final tools = TextFieldTapRegion(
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
            if (widget.onFullPage != null)
              tool(Icons.open_in_full, 'Full page', () {
                stopSpeaking();
                widget.onFullPage!();
              }),
          ]),
        );
    final ghost = Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(color: cs.surfaceContainerHighest.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(8)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.mic, size: 18, color: cs.error),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            _ghost.isEmpty ? 'Listening… speak now.' : '$_ghost…',
            style: TextStyle(fontSize: 16, fontStyle: FontStyle.italic, color: cs.onSurfaceVariant.withValues(alpha: 0.75)),
          ),
        ),
      ]),
    );
    if (widget.page) {
      final narrow = MediaQuery.sizeOf(context).width < 600;
      return Column(children: [
        Container(width: double.infinity, color: const Color(0xFFF6F1E7), padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4), child: Center(child: tools)),
        Expanded(
          child: Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 820),
              margin: EdgeInsets.fromLTRB(narrow ? 8 : 24, 14, narrow ? 8 : 24, 0),
              padding: EdgeInsets.symmetric(horizontal: narrow ? 20 : 72, vertical: narrow ? 16 : 44),
              decoration: const BoxDecoration(color: Color(0xFFFDFAF2), boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 14, offset: Offset(0, 4))]),
              child: TextField(
                controller: c,
                undoController: _undo,
                autofocus: true,
                expands: true,
                maxLines: null,
                textAlignVertical: TextAlignVertical.top,
                style: GoogleFonts.ebGaramond(fontSize: 21, height: 1.6, color: const Color(0xFF2B241B)),
                decoration: InputDecoration.collapsed(hintText: widget.label),
              ),
            ),
          ),
        ),
        if (_listening) ConstrainedBox(constraints: const BoxConstraints(maxWidth: 820), child: ghost),
      ]);
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        tools,
        const SizedBox(height: 6),
        TextField(
          key: PageStorageKey('box ${widget.label}'), // own key, or it clashes with the card's saved open/closed state
          controller: c,
          undoController: _undo,
          minLines: widget.lines,
          maxLines: widget.lines + 10,
          decoration: InputDecoration(labelText: widget.label, border: const OutlineInputBorder(), alignLabelWithHint: true),
        ),
        if (_listening) ghost,
      ]),
    );
  }
}
