import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:portfolio/marks.dart';

MarkedController at(String t, int a, int b) => MarkedController(text: t)..selection = TextSelection(baseOffset: a, extentOffset: b);

void main() {
  test('highlight goes on and off', () {
    final c = at('I study daily', 2, 7)..toggleHighlight();
    expect(c.text, 'I ==study== daily');
    c.selection = const TextSelection(baseOffset: 4, extentOffset: 9);
    c.toggleHighlight();
    expect(c.text, 'I study daily');
  });
  test('highlight over lines keeps quote marks', () {
    final c = at('one\n> two', 0, 9)..toggleHighlight();
    expect(c.text, '==one==\n> ==two==');
  });
  test('comment, quote and speech are added at the cursor', () {
    expect((at('abc def', 3, 3)..addComment('why?')).text, 'abc [[why?]]  def');
    expect((MarkedController(text: 'abc')..addQuote('Never stop', 'Me')).text, 'abc\n> Never stop\n> — Me\n');
    expect((MarkedController(text: 'I went')..addSpoken(' home')).text, 'I went home');
  });
  test('download text has no marks', () {
    expect(plainMarks('a ==b== [[c]]'), 'a b (Comment: c)');
  });
}
