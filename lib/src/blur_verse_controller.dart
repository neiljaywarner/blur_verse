import 'package:flutter/foundation.dart';

import 'blur_models.dart';
import 'blur_selection.dart';

/// Controls blur level, progressive selection, and peek state for [BlurVerse].
///
/// Create a controller when the surrounding UI needs Blur more / Blur less
/// buttons. The caller disposes a controller it creates. A [BlurVerse] without
/// a controller owns and disposes an internal one.
class BlurVerseController extends ChangeNotifier {
  /// Creates a controller.
  ///
  /// [blurLevel] is the number of hidden units. [seed] and [selectionMode]
  /// choose which units hide first. The attached [BlurVerse] updates
  /// [maxBlurLevel] from the current text.
  BlurVerseController({
    int blurLevel = 0,
    int seed = 1,
    BlurSelectionMode selectionMode = BlurSelectionMode.random,
  }) : _blurLevel = blurLevel < 0 ? 0 : blurLevel,
       // Public `seed` maps onto a private field.
       // ignore: prefer_initializing_formals
       _seed = seed,
       // Public `selectionMode` maps onto a private field.
       // ignore: prefer_initializing_formals
       _selectionMode = selectionMode;

  String? _text;
  int _unitCount = 0;
  int _blurLevel;
  int _seed;
  BlurSelectionMode _selectionMode;
  List<int> _order = const <int>[];
  Set<int> _selected = <int>{};
  final Set<int> _peeked = <int>{};
  final Set<int> _toggled = <int>{};

  /// Current text bound by the widget, if any.
  String? get text => _text;

  /// Number of hideable units in the current text.
  int get unitCount => _unitCount;

  /// Number of units currently selected for hiding.
  int get blurLevel => _blurLevel;

  /// Highest valid [blurLevel] for the current text.
  int get maxBlurLevel => _unitCount;

  /// Hidden share of units, from `0.0` to `1.0`.
  double get blurredFraction {
    if (_unitCount == 0) {
      return 0;
    }
    return _blurLevel / _unitCount;
  }

  /// Seed used for [BlurSelectionMode.random].
  int get seed => _seed;

  /// Current selection strategy.
  BlurSelectionMode get selectionMode => _selectionMode;

  /// Indexes currently revealed by peek or tap-toggle.
  Set<int> get peekedIndices => Set<int>.unmodifiable(<int>{..._peeked, ..._toggled});

  /// Snapshot of the current state.
  BlurVerseChange get change => BlurVerseChange(
    blurLevel: _blurLevel,
    maxBlurLevel: maxBlurLevel,
    blurredFraction: blurredFraction,
    peekedIndices: peekedIndices,
  );

  /// Whether [index] is selected for hiding at the current level.
  bool isSelected(int index) => _selected.contains(index);

  /// Whether [index] is temporarily revealed.
  bool isPeeked(int index) => _peeked.contains(index) || _toggled.contains(index);

  /// Whether [index] should currently appear blurred.
  bool isBlurred(int index) => isSelected(index) && !isPeeked(index);

  /// Binds this controller to the text rendered by [BlurVerse].
  ///
  /// When [text] changes, the blur level and peeks reset. Selection stays
  /// deterministic for a given [seed] and [selectionMode].
  void sync({
    required String text,
    required int unitCount,
    required int seed,
    required BlurSelectionMode selectionMode,
    bool notify = true,
  }) {
    final textChanged = _text != null && _text != text;
    final selectionChanged =
        _unitCount != unitCount || _seed != seed || _selectionMode != selectionMode;
    if (!textChanged && !selectionChanged && _text == text) {
      return;
    }

    _text = text;
    _unitCount = unitCount;
    _seed = seed;
    _selectionMode = selectionMode;
    _order = progressiveBlurOrder(unitCount: unitCount, seed: seed, mode: selectionMode);

    if (textChanged) {
      _blurLevel = 0;
      _peeked.clear();
      _toggled.clear();
    } else {
      _blurLevel = _blurLevel.clamp(0, _unitCount);
      _peeked.removeWhere((index) => index >= _unitCount);
      _toggled.removeWhere((index) => index >= _unitCount);
    }
    _rebuildSelected();
    if (notify) {
      notifyListeners();
    }
  }

  void _rebuildSelected() {
    _selected = blurredUnitIndexes(order: _order, blurLevel: _blurLevel);
  }

  /// Sets the number of hidden units.
  void setBlurLevel(int level) {
    final next = level.clamp(0, maxBlurLevel);
    if (next == _blurLevel && _peeked.isEmpty && _toggled.isEmpty) {
      return;
    }
    _blurLevel = next;
    _peeked.clear();
    _toggled.clear();
    _rebuildSelected();
    notifyListeners();
  }

  /// Sets the hidden share of units.
  void setBlurredFraction(double fraction) {
    setBlurLevel(blurLevelForFraction(fraction, _unitCount));
  }

  /// Hides one more unit, using the progressive order.
  void blurMore() => setBlurLevel(_blurLevel + 1);

  /// Reveals one previously hidden unit.
  void blurLess() => setBlurLevel(_blurLevel - 1);

  /// Reveals the most recently hidden unit.
  ///
  /// This is the memorization counterpart of [blurMore] and matches [blurLess].
  void revealNext() => blurLess();

  /// Shows every unit and clears peeks.
  void revealAll() => setBlurLevel(0);

  /// Restores the fully visible state.
  void reset() => revealAll();

  /// Temporarily reveals a hidden unit.
  void peek(int index) {
    if (!_isValidIndex(index) || !isSelected(index) || _peeked.contains(index)) {
      return;
    }
    _peeked.add(index);
    notifyListeners();
  }

  /// Ends a temporary peek.
  ///
  /// When [index] is omitted, every press-and-hold or timed peek ends. Tap
  /// toggles stay revealed until [toggleReveal] or a blur-level change.
  void endPeek([int? index]) {
    if (index == null) {
      if (_peeked.isEmpty) {
        return;
      }
      _peeked.clear();
      notifyListeners();
      return;
    }
    if (_peeked.remove(index)) {
      notifyListeners();
    }
  }

  /// Toggles a persistent reveal for a hidden unit.
  void toggleReveal(int index) {
    if (!_isValidIndex(index) || !isSelected(index)) {
      return;
    }
    if (!_toggled.add(index)) {
      _toggled.remove(index);
    }
    notifyListeners();
  }

  bool _isValidIndex(int index) => index >= 0 && index < _unitCount;
}
