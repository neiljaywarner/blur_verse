import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'blur_models.dart';
import 'blur_selection.dart';
import 'blur_verse_controller.dart';

/// Displays caller-supplied text with progressive, peekable blurring.
///
/// Use this widget for Scripture memorization or any other text. Selection is
/// deterministic for a given [seed], so rebuilds keep the same units hidden and
/// raising the blur level only hides additional units.
class BlurVerse extends StatefulWidget {
  /// Creates a blurring text view.
  const BlurVerse({
    super.key,
    required this.text,
    this.controller,
    this.blurSigma = 3.2,
    this.blurredFraction = 0.0,
    this.unit = BlurUnit.word,
    this.seed,
    this.selectionMode,
    this.peekMode = BlurPeekMode.tapToggle,
    this.peekDuration = const Duration(milliseconds: 1600),
    this.keepFirstLetter = false,
    this.style,
    this.textAlign = TextAlign.start,
    this.textDirection,
    this.animationDuration = const Duration(milliseconds: 180),
    this.onChanged,
    this.hiddenWordLabel = 'Hidden word',
    this.hiddenLineLabel = 'Hidden line',
    this.revealActionLabel = 'Reveal',
    this.hideActionLabel = 'Hide',
    this.revealHiddenTextInSemantics = false,
  });

  /// Text to display. Any translation or non-Bible text is accepted.
  final String text;

  /// Optional external controller.
  ///
  /// When omitted, the widget creates and disposes its own controller.
  final BlurVerseController? controller;

  /// Blur strength applied to hidden units.
  final double blurSigma;

  /// Initial hidden share when [controller] is omitted.
  ///
  /// `0.0` shows clear text. `1.0` hides every unit. Ignored when [controller]
  /// is provided, because the controller owns the blur level.
  final double blurredFraction;

  /// Whether hiding operates on words or lines.
  final BlurUnit unit;

  /// Seed for [BlurSelectionMode.random].
  ///
  /// When omitted, an attached [controller] keeps its own seed. A widget-owned
  /// controller uses `1`.
  final int? seed;

  /// Order used as the blur level changes.
  ///
  /// When omitted, an attached [controller] keeps its own mode. A widget-owned
  /// controller uses [BlurSelectionMode.random].
  final BlurSelectionMode? selectionMode;

  /// Peek interaction for hidden units.
  final BlurPeekMode peekMode;

  /// How long a tap peek stays visible.
  ///
  /// [Duration.zero] keeps a tapped unit revealed until it is tapped again.
  final Duration peekDuration;

  /// When true, the first grapheme of a hidden word stays visible as a hint.
  final bool keepFirstLetter;

  /// Text style. Defaults to [DefaultTextStyle].
  final TextStyle? style;

  /// Alignment of the rendered text.
  final TextAlign textAlign;

  /// Optional text direction. Defaults to [Directionality] of the context.
  final TextDirection? textDirection;

  /// Duration of blur transitions. Ignored when animations are disabled.
  final Duration animationDuration;

  /// Called when blur level or peek state changes.
  final BlurVerseChanged? onChanged;

  /// Semantics label announced for a hidden word.
  final String hiddenWordLabel;

  /// Semantics label announced for a hidden line.
  final String hiddenLineLabel;

  /// Semantics action label that reveals a hidden unit.
  final String revealActionLabel;

  /// Semantics action label that hides a peeked unit.
  final String hideActionLabel;

  /// When true, screen readers receive the original hidden text.
  ///
  /// The default is false so assistive tech does not spoil memorization.
  final bool revealHiddenTextInSemantics;

  @override
  State<BlurVerse> createState() => _BlurVerseState();
}

class _BlurVerseState extends State<BlurVerse> {
  BlurVerseController? _internalController;
  final Map<int, Timer> _peekTimers = <int, Timer>{};
  final Set<int> _holdPeeks = <int>{};
  int _bindingGeneration = 0;

  BlurVerseController get _controller => widget.controller ?? _internalController!;

  @override
  void initState() {
    super.initState();
    _ensureController();
    _syncController(applyInitialFraction: widget.controller == null);
    _controller.addListener(_handleControllerChanged);
  }

  @override
  void didUpdateWidget(covariant BlurVerse oldWidget) {
    super.didUpdateWidget(oldWidget);
    final previous = oldWidget.controller ?? _internalController;
    previous?.removeListener(_handleControllerChanged);
    if (oldWidget.controller != widget.controller || oldWidget.text != widget.text) {
      if (oldWidget.controller != widget.controller && previous != null) {
        _endOwnedTemporaryPeeks(previous);
      }
      _bindingGeneration += 1;
      _cancelPeekTimers();
      _holdPeeks.clear();
    }
    if (oldWidget.controller != widget.controller) {
      if (oldWidget.controller == null && widget.controller != null) {
        _internalController?.dispose();
        _internalController = null;
      }
      _ensureController();
    }
    final before = _controller.change;
    _syncController(
      applyInitialFraction:
          widget.controller == null &&
          (oldWidget.controller != null || oldWidget.blurredFraction != widget.blurredFraction),
    );
    _controller.addListener(_handleControllerChanged);
    _reportSyncChange(before);
  }

  @override
  void dispose() {
    _controller.removeListener(_handleControllerChanged);
    _endOwnedTemporaryPeeks(_controller);
    _cancelPeekTimers();
    _internalController?.dispose();
    super.dispose();
  }

  void _ensureController() {
    if (widget.controller == null) {
      _internalController ??= BlurVerseController(
        seed: widget.seed ?? 1,
        selectionMode: widget.selectionMode ?? BlurSelectionMode.random,
      );
    }
  }

  void _syncController({required bool applyInitialFraction}) {
    final tokens = tokenizeBlurText(widget.text, widget.unit);
    final unitCount = tokens.where((token) => token.isUnit).length;
    _controller.sync(
      text: widget.text,
      unitCount: unitCount,
      seed: widget.seed ?? _controller.seed,
      selectionMode: widget.selectionMode ?? _controller.selectionMode,
      notify: false,
    );
    if (applyInitialFraction) {
      _controller.setBlurredFraction(widget.blurredFraction);
    }
  }

  void _handleControllerChanged() {
    widget.onChanged?.call(_controller.change);
    if (mounted) {
      setState(() {});
    }
  }

  void _reportSyncChange(BlurVerseChange before) {
    final after = _controller.change;
    if (after == before) {
      return;
    }
    final controller = _controller;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !identical(_controller, controller)) {
        return;
      }
      widget.onChanged?.call(controller.change);
    });
  }

  void _cancelPeekTimers() {
    for (final timer in _peekTimers.values) {
      timer.cancel();
    }
    _peekTimers.clear();
  }

  void _endOwnedTemporaryPeeks(BlurVerseController controller) {
    final indexes = <int>{..._peekTimers.keys, ..._holdPeeks};
    _holdPeeks.clear();
    for (final index in indexes) {
      controller.endPeek(index);
    }
  }

  Duration _effectiveAnimationDuration(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return Duration.zero;
    }
    return widget.animationDuration;
  }

  void _revealFromSemantics(int index) {
    if (_controller.isBlurred(index)) {
      _startPeek(index, timed: widget.peekDuration > Duration.zero);
    } else if (_controller.isPeeked(index)) {
      _hidePeek(index);
    }
  }

  void _startPeek(int index, {required bool timed}) {
    final controller = _controller;
    final generation = _bindingGeneration;
    controller.peek(index);
    _peekTimers.remove(index)?.cancel();
    if (timed && widget.peekDuration > Duration.zero) {
      _peekTimers[index] = Timer(widget.peekDuration, () {
        _peekTimers.remove(index);
        if (!mounted || generation != _bindingGeneration || !identical(_controller, controller)) {
          return;
        }
        controller.endPeek(index);
      });
    }
  }

  void _hidePeek(int index) {
    _peekTimers.remove(index)?.cancel();
    _holdPeeks.remove(index);
    _controller.endPeek(index);
    if (_controller.peekedIndices.contains(index)) {
      _controller.toggleReveal(index);
    }
  }

  void _handleTap(int index) {
    if (widget.peekMode != BlurPeekMode.tapToggle || !_controller.isSelected(index)) {
      return;
    }
    if (widget.peekDuration == Duration.zero) {
      _controller.toggleReveal(index);
      return;
    }
    if (_controller.isPeeked(index)) {
      _hidePeek(index);
    } else {
      _startPeek(index, timed: true);
    }
  }

  void _handlePressStart(int index) {
    if (widget.peekMode == BlurPeekMode.disabled || !_controller.isSelected(index)) {
      return;
    }
    if (widget.peekMode == BlurPeekMode.pressAndHold) {
      _holdPeeks.add(index);
      _startPeek(index, timed: false);
    }
  }

  void _handlePressEnd(int index) {
    if (widget.peekMode == BlurPeekMode.pressAndHold && _holdPeeks.remove(index)) {
      _controller.endPeek(index);
    }
  }

  void _handleKeyActivate(int index) {
    if (widget.peekMode == BlurPeekMode.pressAndHold) {
      _handlePressStart(index);
      return;
    }
    _handleTap(index);
  }

  void _handleKeyRelease(int index) {
    if (widget.peekMode == BlurPeekMode.pressAndHold) {
      _handlePressEnd(index);
    }
  }

  void _handleLongPressStart(int index) {
    if (widget.peekMode == BlurPeekMode.disabled || !_controller.isSelected(index)) {
      return;
    }
    _holdPeeks.add(index);
    _startPeek(index, timed: false);
  }

  void _handleLongPressEnd(int index) {
    if (_holdPeeks.remove(index)) {
      _controller.endPeek(index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = tokenizeBlurText(widget.text, widget.unit);
    if (tokens.isEmpty) {
      return const SizedBox.shrink();
    }

    final defaultStyle = DefaultTextStyle.of(context).style;
    final style = defaultStyle.merge(widget.style);
    final textDirection = widget.textDirection ?? Directionality.of(context);
    final animationDuration = _effectiveAnimationDuration(context);
    final hiddenLabel = widget.unit == BlurUnit.line
        ? widget.hiddenLineLabel
        : widget.hiddenWordLabel;

    return Text.rich(
      TextSpan(
        style: style,
        children: <InlineSpan>[
          for (final token in tokens)
            if (!token.isUnit)
              TextSpan(text: token.text)
            else
              WidgetSpan(
                alignment: PlaceholderAlignment.baseline,
                baseline: TextBaseline.alphabetic,
                child: _BlurUnit(
                  key: ValueKey<String>('blur-verse-unit-${token.unitIndex}'),
                  text: token.text,
                  style: style,
                  textDirection: textDirection,
                  blurred: _controller.isBlurred(token.unitIndex!),
                  selected: _controller.isSelected(token.unitIndex!),
                  peeked: _controller.isPeeked(token.unitIndex!),
                  sigma: widget.blurSigma,
                  keepFirstLetter: widget.keepFirstLetter && widget.unit == BlurUnit.word,
                  animationDuration: animationDuration,
                  hiddenLabel: hiddenLabel,
                  revealActionLabel: widget.revealActionLabel,
                  hideActionLabel: widget.hideActionLabel,
                  revealHiddenTextInSemantics: widget.revealHiddenTextInSemantics,
                  onTap: () => _handleTap(token.unitIndex!),
                  onKeyActivate: () => _handleKeyActivate(token.unitIndex!),
                  onKeyRelease: () => _handleKeyRelease(token.unitIndex!),
                  onPressStart: () => _handlePressStart(token.unitIndex!),
                  onPressEnd: () => _handlePressEnd(token.unitIndex!),
                  onLongPressStart: () => _handleLongPressStart(token.unitIndex!),
                  onLongPressEnd: () => _handleLongPressEnd(token.unitIndex!),
                  onSemanticsReveal: () => _revealFromSemantics(token.unitIndex!),
                ),
              ),
        ],
      ),
      textAlign: widget.textAlign,
      textDirection: textDirection,
    );
  }
}

class _BlurUnit extends StatelessWidget {
  const _BlurUnit({
    super.key,
    required this.text,
    required this.style,
    required this.textDirection,
    required this.blurred,
    required this.selected,
    required this.peeked,
    required this.sigma,
    required this.keepFirstLetter,
    required this.animationDuration,
    required this.hiddenLabel,
    required this.revealActionLabel,
    required this.hideActionLabel,
    required this.revealHiddenTextInSemantics,
    required this.onTap,
    required this.onKeyActivate,
    required this.onKeyRelease,
    required this.onPressStart,
    required this.onPressEnd,
    required this.onLongPressStart,
    required this.onLongPressEnd,
    required this.onSemanticsReveal,
  });

  final String text;
  final TextStyle style;
  final TextDirection textDirection;
  final bool blurred;
  final bool selected;
  final bool peeked;
  final double sigma;
  final bool keepFirstLetter;
  final Duration animationDuration;
  final String hiddenLabel;
  final String revealActionLabel;
  final String hideActionLabel;
  final bool revealHiddenTextInSemantics;
  final VoidCallback onTap;
  final VoidCallback onKeyActivate;
  final VoidCallback onKeyRelease;
  final VoidCallback onPressStart;
  final VoidCallback onPressEnd;
  final VoidCallback onLongPressStart;
  final VoidCallback onLongPressEnd;
  final VoidCallback onSemanticsReveal;

  @override
  Widget build(BuildContext context) {
    final hideFromSemantics = blurred && !revealHiddenTextInSemantics;
    final label = hideFromSemantics ? hiddenLabel : text;

    Widget child = _BlurredText(
      text: text,
      style: style,
      textDirection: textDirection,
      blurred: blurred,
      sigma: sigma,
      keepFirstLetter: keepFirstLetter,
      animationDuration: animationDuration,
    );

    child = Listener(
      onPointerDown: selected ? (_) => onPressStart() : null,
      onPointerUp: selected ? (_) => onPressEnd() : null,
      onPointerCancel: selected ? (_) => onPressEnd() : null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: selected ? onTap : null,
        onLongPressStart: selected ? (_) => onLongPressStart() : null,
        onLongPressEnd: selected ? (_) => onLongPressEnd() : null,
        onLongPressCancel: selected ? onLongPressEnd : null,
        child: child,
      ),
    );

    return Focus(
      canRequestFocus: selected,
      onKeyEvent: (node, event) {
        if (!selected) {
          return KeyEventResult.ignored;
        }
        final activates =
            event.logicalKey == LogicalKeyboardKey.enter ||
            event.logicalKey == LogicalKeyboardKey.space;
        if (!activates) {
          return KeyEventResult.ignored;
        }
        if (event is KeyDownEvent) {
          onKeyActivate();
          return KeyEventResult.handled;
        }
        if (event is KeyUpEvent) {
          onKeyRelease();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Semantics(
        button: selected,
        label: label,
        excludeSemantics: true,
        onTap: selected ? onSemanticsReveal : null,
        hint: selected ? (peeked ? hideActionLabel : revealActionLabel) : null,
        child: child,
      ),
    );
  }
}

class _BlurredText extends StatelessWidget {
  const _BlurredText({
    required this.text,
    required this.style,
    required this.textDirection,
    required this.blurred,
    required this.sigma,
    required this.keepFirstLetter,
    required this.animationDuration,
  });

  final String text;
  final TextStyle style;
  final TextDirection textDirection;
  final bool blurred;
  final double sigma;
  final bool keepFirstLetter;
  final Duration animationDuration;

  @override
  Widget build(BuildContext context) {
    final targetSigma = blurred ? sigma : 0.0;
    if (!keepFirstLetter || text.isEmpty) {
      return _maybeBlur(
        sigma: targetSigma,
        child: Text(text, style: style, textDirection: textDirection),
      );
    }

    final characters = text.characters;
    final hint = characters.first;
    final rest = characters.skip(1).toString();
    return Row(
      mainAxisSize: MainAxisSize.min,
      textDirection: textDirection,
      children: <Widget>[
        Text(hint, style: style, textDirection: textDirection),
        if (rest.isNotEmpty)
          _maybeBlur(
            sigma: targetSigma,
            child: Text(rest, style: style, textDirection: textDirection),
          ),
      ],
    );
  }

  Widget _maybeBlur({required double sigma, required Widget child}) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: sigma),
      duration: animationDuration,
      builder: (context, value, animatedChild) {
        if (value <= 0.01) {
          return animatedChild!;
        }
        return ImageFiltered(
          imageFilter: ui.ImageFilter.blur(sigmaX: value, sigmaY: value),
          child: animatedChild,
        );
      },
      child: child,
    );
  }
}
