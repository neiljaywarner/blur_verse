import 'dart:math';

import 'blur_models.dart';

/// A slice of source text: either a hideable unit or a separator.
class BlurToken {
  /// Creates a token.
  const BlurToken({required this.text, required this.unitIndex});

  /// Original characters, including whitespace for separators.
  final String text;

  /// Index among hideable units, or `null` when this token is a separator.
  final int? unitIndex;

  /// Whether this token can be blurred.
  bool get isUnit => unitIndex != null;
}

/// Splits [text] into units and the separators between them.
///
/// Word mode keeps whitespace, including newlines. Line mode treats each line
/// as one unit and keeps the newline separators.
List<BlurToken> tokenizeBlurText(String text, BlurUnit unit) {
  if (text.isEmpty) {
    return const <BlurToken>[];
  }

  if (unit == BlurUnit.line) {
    final tokens = <BlurToken>[];
    final lines = text.split('\n');
    var unitIndex = 0;
    for (var i = 0; i < lines.length; i++) {
      if (lines[i].isNotEmpty) {
        tokens.add(BlurToken(text: lines[i], unitIndex: unitIndex));
        unitIndex += 1;
      }
      if (i < lines.length - 1) {
        tokens.add(const BlurToken(text: '\n', unitIndex: null));
      }
    }
    return tokens;
  }

  final tokens = <BlurToken>[];
  final pattern = RegExp(r'\S+|\s+');
  var unitIndex = 0;
  for (final match in pattern.allMatches(text)) {
    final value = match.group(0)!;
    if (value.trim().isEmpty) {
      tokens.add(BlurToken(text: value, unitIndex: null));
    } else {
      tokens.add(BlurToken(text: value, unitIndex: unitIndex));
      unitIndex += 1;
    }
  }
  return tokens;
}

/// Returns the order in which units become hidden as the blur level rises.
///
/// The result is a permutation of `0 .. unitCount-1`. Because later levels take
/// a longer prefix of this list, raising the level only hides additional units.
List<int> progressiveBlurOrder({
  required int unitCount,
  required int seed,
  required BlurSelectionMode mode,
}) {
  if (unitCount <= 0) {
    return const <int>[];
  }

  switch (mode) {
    case BlurSelectionMode.random:
      final order = List<int>.generate(unitCount, (index) => index);
      order.shuffle(Random(seed));
      return order;
    case BlurSelectionMode.everyOther:
      return <int>[
        for (var i = 0; i < unitCount; i += 2) i,
        for (var i = 1; i < unitCount; i += 2) i,
      ];
    case BlurSelectionMode.trailing:
      return <int>[for (var i = unitCount - 1; i >= 0; i--) i];
  }
}

/// Unit indexes hidden at [blurLevel] for the given [order].
Set<int> blurredUnitIndexes({required List<int> order, required int blurLevel}) {
  if (order.isEmpty || blurLevel <= 0) {
    return <int>{};
  }
  final count = blurLevel.clamp(0, order.length);
  return order.take(count).toSet();
}

/// Converts a `0.0..1.0` fraction into a blur level for [unitCount] units.
int blurLevelForFraction(double fraction, int unitCount) {
  if (unitCount <= 0) {
    return 0;
  }
  final clamped = fraction.clamp(0.0, 1.0);
  return (clamped * unitCount).round().clamp(0, unitCount);
}
