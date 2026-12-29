/// How [BlurVerse] splits caller-supplied text into hideable units.
enum BlurUnit {
  /// Hide individual whitespace-separated words.
  word,

  /// Hide whole lines, split on newline characters.
  line,
}

/// How a blurred unit can be peeked without changing the blur level.
enum BlurPeekMode {
  /// Tap a blurred unit to reveal it.
  ///
  /// When [BlurVerse.peekDuration] is greater than zero, the unit hides again
  /// after that duration. [Duration.zero] keeps it revealed until tapped again.
  tapToggle,

  /// Reveal a blurred unit while the pointer is held down, then hide it.
  pressAndHold,

  /// Disable peek gestures. Screen-reader reveal actions still work.
  disabled,
}

/// Deterministic order used when the blur level rises or falls.
enum BlurSelectionMode {
  /// Seeded shuffle. The same seed always hides units in the same order.
  random,

  /// Hide even-indexed units first, then odd-indexed units.
  everyOther,

  /// Hide from the end of the text toward the start.
  trailing,
}

/// Snapshot of [BlurVerseController] state reported through [BlurVerse.onChanged].
class BlurVerseChange {
  /// Creates a state snapshot.
  const BlurVerseChange({
    required this.blurLevel,
    required this.maxBlurLevel,
    required this.blurredFraction,
    required this.peekedIndices,
  });

  /// Current number of hidden units.
  final int blurLevel;

  /// Maximum blur level for the current text.
  final int maxBlurLevel;

  /// Hidden share of units, from `0.0` (clear) to `1.0` (fully blurred).
  final double blurredFraction;

  /// Unit indexes that are temporarily revealed by peek or toggle.
  final Set<int> peekedIndices;

  @override
  bool operator ==(Object other) {
    return other is BlurVerseChange &&
        other.blurLevel == blurLevel &&
        other.maxBlurLevel == maxBlurLevel &&
        other.blurredFraction == blurredFraction &&
        _setEquals(other.peekedIndices, peekedIndices);
  }

  @override
  int get hashCode =>
      Object.hash(blurLevel, maxBlurLevel, blurredFraction, Object.hashAllUnordered(peekedIndices));
}

bool _setEquals(Set<int> a, Set<int> b) {
  if (a.length != b.length) {
    return false;
  }
  return a.containsAll(b);
}

/// Called when blur level or peek state changes.
typedef BlurVerseChanged = void Function(BlurVerseChange change);
