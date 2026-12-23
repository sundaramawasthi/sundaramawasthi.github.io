// Simple marks inside normal text, so the writing stays readable anywhere:
//   ==words==   highlighted words
//   [[words]]   a comment
//   > words     a quote (whole line)
import 'package:flutter/material.dart';

final _mark = RegExp(r'==(.+?)==|\[\[(.+?)\]\]');
const highlightColor = Color(0xFFFFE27A);

/// Splits one line into (kind, words): kind is 'text', 'highlight' or 'comment'.
List<(String, String)> splitMarks(String line) {
  final out = <(String, String)>[];
  var at = 0;
  for (final m in _mark.allMatches(line)) {
    if (m.start > at) out.add(('text', line.substring(at, m.start)));
    out.add(m[1] != null ? ('highlight', m[1]!) : ('comment', m[2]!));
    at = m.end;
  }
  if (at < line.length) out.add(('text', line.substring(at)));
  return out;
}

/// Text for the download file, without the marks.
String plainMarks(String text) =>
    text.replaceAllMapped(_mark, (m) => m[1] ?? '(Comment: ${m[2]})');

/// A text box controller that shows the marks in colour while writing.
class MarkedController extends TextEditingController {
  MarkedController({super.text});

  @override
  TextSpan buildTextSpan({required BuildContext context, TextStyle? style, required bool withComposing}) {
    final cs = Theme.of(context).colorScheme;
    final faint = TextStyle(color: cs.outline);
    final spans = <TextSpan>[];
    final lines = text.split('\n');
    for (var i = 0; i < lines.length; i++) {
      final base = lines[i].startsWith('>') ? TextStyle(fontStyle: FontStyle.italic, color: cs.primary) : null;
      for (final (kind, words) in splitMarks(lines[i])) {
        if (kind == 'text') {
          spans.add(TextSpan(text: words, style: base));
        } else if (kind == 'highlight') {
          spans.addAll([
            TextSpan(text: '==', style: faint),
            TextSpan(text: words, style: const TextStyle(backgroundColor: highlightColor, color: Colors.black)),
            TextSpan(text: '==', style: faint),
          ]);
        } else {
          spans.addAll([
            TextSpan(text: '[[', style: faint),
            TextSpan(text: words, style: TextStyle(fontStyle: FontStyle.italic, color: cs.secondary)),
            TextSpan(text: ']]', style: faint),
          ]);
        }
      }
      if (i < lines.length - 1) spans.add(const TextSpan(text: '\n'));
    }
    return TextSpan(style: style, children: spans);
  }

  TextSelection get _sel => selection.isValid ? selection : TextSelection.collapsed(offset: text.length);
  bool get hasSelection => selection.isValid && !selection.isCollapsed;
  String get selected => hasSelection ? selection.textInside(text) : '';

  /// Replaces the selected words, or adds at the cursor.
  void put(String words) {
    final s = _sel;
    value = TextEditingValue(
      text: text.replaceRange(s.start, s.end, words),
      selection: TextSelection.collapsed(offset: s.start + words.length),
    );
  }

  /// Highlights the selected words, or removes the highlight if it is there already.
  void toggleHighlight() {
    var s = _sel;
    if (s.start >= 2 && s.end + 2 <= text.length && text.substring(s.start - 2, s.start) == '==' && text.substring(s.end, s.end + 2) == '==') {
      s = TextSelection(baseOffset: s.start - 2, extentOffset: s.end + 2);
    }
    final old = s.textInside(text);
    final words = old.contains('==')
        ? old.replaceAll('==', '')
        : old.split('\n').map((l) {
            if (l.trim().isEmpty) return l;
            final start = l.startsWith('> ') ? '> ' : '';
            return '$start==${l.substring(start.length).trim()}==';
          }).join('\n');
    value = TextEditingValue(
      text: text.replaceRange(s.start, s.end, words),
      selection: TextSelection.collapsed(offset: s.start + words.length),
    );
  }

  void addComment(String comment) {
    selection = TextSelection.collapsed(offset: _sel.end);
    put(' [[${_oneLine(comment)}]] ');
  }

  void addQuote(String quote, String by) {
    selection = TextSelection.collapsed(offset: _sel.end);
    final before = text.substring(0, selection.start);
    final lines = quote.trim().split('\n').where((l) => l.trim().isNotEmpty).map((l) => '> ${l.trim()}').join('\n');
    put('${before.isEmpty || before.endsWith('\n') ? '' : '\n'}$lines${by.trim().isEmpty ? '' : '\n> — ${_oneLine(by)}'}\n');
  }

  /// Adds spoken words at the cursor with a space where one is needed.
  void addSpoken(String words) {
    final before = text.substring(0, _sel.start);
    final gap = before.isEmpty || RegExp(r'\s$').hasMatch(before) ? '' : ' ';
    put('$gap${words.trim()}');
  }

  static String _oneLine(String s) => s.replaceAll(RegExp(r'\s+'), ' ').replaceAll(']]', ']').trim();
}

/// Shows marked text on a book page.
class MarkedText extends StatelessWidget {
  final String text;
  final TextStyle style;
  final Color accent;
  const MarkedText(this.text, {super.key, required this.style, required this.accent});

  InlineSpan _span(String line, TextStyle base) => TextSpan(style: base, children: [
        for (final (kind, words) in splitMarks(line))
          TextSpan(
            text: kind == 'comment' ? '($words)' : words,
            style: switch (kind) {
              'highlight' => const TextStyle(backgroundColor: highlightColor, color: Color(0xFF2B241B)),
              'comment' => TextStyle(fontStyle: FontStyle.italic, color: accent, fontSize: (style.fontSize ?? 16) * 0.85),
              _ => null,
            },
          ),
      ]);

  @override
  Widget build(BuildContext context) {
    final blocks = <Widget>[];
    final group = <String>[];
    var quote = false;
    void flush() {
      if (group.isEmpty) return;
      final lines = [...group];
      group.clear();
      final base = quote ? style.copyWith(fontStyle: FontStyle.italic, fontSize: (style.fontSize ?? 16) * 1.08) : style;
      final body = Text.rich(
        TextSpan(children: [
          for (var i = 0; i < lines.length; i++) ...[if (i > 0) const TextSpan(text: '\n'), _span(lines[i], base)],
        ]),
      );
      blocks.add(quote
          ? Container(
              margin: const EdgeInsets.symmetric(vertical: 12),
              padding: const EdgeInsets.fromLTRB(18, 6, 8, 6),
              decoration: BoxDecoration(border: Border(left: BorderSide(color: accent, width: 3))),
              child: body,
            )
          : body);
    }

    for (final raw in text.split('\n')) {
      final isQuote = raw.startsWith('>');
      if (isQuote != quote) flush();
      quote = isQuote;
      group.add(isQuote ? raw.substring(1).trimLeft() : raw);
    }
    flush();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: blocks);
  }
}
