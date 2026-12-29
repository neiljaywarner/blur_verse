import 'package:blur_verse/blur_verse.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('BlurVerseChange equality compares level, fraction, and peeks', () {
    const a = BlurVerseChange(
      blurLevel: 2,
      maxBlurLevel: 8,
      blurredFraction: 0.25,
      peekedIndices: <int>{1, 3},
    );
    const b = BlurVerseChange(
      blurLevel: 2,
      maxBlurLevel: 8,
      blurredFraction: 0.25,
      peekedIndices: <int>{3, 1},
    );
    const c = BlurVerseChange(
      blurLevel: 3,
      maxBlurLevel: 8,
      blurredFraction: 0.375,
      peekedIndices: <int>{1, 3},
    );
    const d = BlurVerseChange(
      blurLevel: 2,
      maxBlurLevel: 8,
      blurredFraction: 0.25,
      peekedIndices: <int>{1},
    );

    expect(a, b);
    expect(a.hashCode, b.hashCode);
    expect(a, isNot(c));
    expect(a, isNot(d));
    expect(a == Object(), isFalse);
  });
}
