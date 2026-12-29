import 'package:blur_verse/src/blur_models.dart';
import 'package:blur_verse/src/blur_selection.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const sample = 'God is our refuge and strength, a very present help in trouble.';

  test('word tokenizer keeps punctuation attached and preserves spaces', () {
    final tokens = tokenizeBlurText(sample, BlurUnit.word);
    expect(tokens.where((token) => token.isUnit).map((token) => token.text), <String>[
      'God',
      'is',
      'our',
      'refuge',
      'and',
      'strength,',
      'a',
      'very',
      'present',
      'help',
      'in',
      'trouble.',
    ]);
    expect(tokens.map((token) => token.text).join(), sample);
  });

  test('word tokenizer keeps newlines and repeated spaces as separators', () {
    const text = 'God  is\nour refuge';
    final tokens = tokenizeBlurText(text, BlurUnit.word);
    expect(tokens.map((token) => token.text).join(), text);
    expect(tokens.where((token) => token.isUnit).map((token) => token.text), <String>[
      'God',
      'is',
      'our',
      'refuge',
    ]);
  });

  test('line tokenizer keeps newline separators', () {
    const text = 'God is our refuge\nand strength';
    final tokens = tokenizeBlurText(text, BlurUnit.line);
    expect(tokens.map((token) => token.text).toList(), <String>[
      'God is our refuge',
      '\n',
      'and strength',
    ]);
    expect(tokens.where((token) => token.isUnit).length, 2);
  });

  test('line tokenizer skips empty lines as units but keeps breaks', () {
    const text = 'God is our refuge\n\nand strength\n';
    final tokens = tokenizeBlurText(text, BlurUnit.line);
    expect(tokens.where((token) => token.isUnit).map((token) => token.text), <String>[
      'God is our refuge',
      'and strength',
    ]);
    expect(tokens.map((token) => token.text).join(), text);
  });

  test('empty text produces no tokens', () {
    expect(tokenizeBlurText('', BlurUnit.word), isEmpty);
    expect(tokenizeBlurText('', BlurUnit.line), isEmpty);
  });

  test('random selection is deterministic for a given seed', () {
    final first = progressiveBlurOrder(unitCount: 12, seed: 7, mode: BlurSelectionMode.random);
    final second = progressiveBlurOrder(unitCount: 12, seed: 7, mode: BlurSelectionMode.random);
    final otherSeed = progressiveBlurOrder(unitCount: 12, seed: 8, mode: BlurSelectionMode.random);
    expect(first, second);
    expect(first, isNot(otherSeed));
    expect(first.toSet(), Set<int>.from(List<int>.generate(12, (index) => index)));
  });

  test('raising the blur level hides a superset of the previous units', () {
    for (final mode in BlurSelectionMode.values) {
      final order = progressiveBlurOrder(unitCount: 10, seed: 3, mode: mode);
      var previous = <int>{};
      for (var level = 0; level <= 10; level++) {
        final current = blurredUnitIndexes(order: order, blurLevel: level);
        expect(current.containsAll(previous), isTrue, reason: '$mode level $level');
        expect(current.length, level);
        previous = current;
      }
    }
  });

  test('every-other mode hides even indexes first', () {
    final order = progressiveBlurOrder(unitCount: 6, seed: 1, mode: BlurSelectionMode.everyOther);
    expect(order, <int>[0, 2, 4, 1, 3, 5]);
    expect(blurredUnitIndexes(order: order, blurLevel: 3), <int>{0, 2, 4});
  });

  test('trailing line-up mode hides from the end', () {
    final order = progressiveBlurOrder(unitCount: 4, seed: 1, mode: BlurSelectionMode.trailing);
    expect(order, <int>[3, 2, 1, 0]);
    expect(blurredUnitIndexes(order: order, blurLevel: 2), <int>{3, 2});
  });

  test('zero units produce an empty order', () {
    expect(progressiveBlurOrder(unitCount: 0, seed: 1, mode: BlurSelectionMode.random), isEmpty);
    expect(blurredUnitIndexes(order: const <int>[], blurLevel: 3), isEmpty);
  });

  test('fraction conversion rounds and clamps to a unit count', () {
    expect(blurLevelForFraction(0, 10), 0);
    expect(blurLevelForFraction(0.5, 10), 5);
    expect(blurLevelForFraction(1, 10), 10);
    expect(blurLevelForFraction(2, 10), 10);
    expect(blurLevelForFraction(-1, 10), 0);
    expect(blurLevelForFraction(0.5, 0), 0);
  });
}
