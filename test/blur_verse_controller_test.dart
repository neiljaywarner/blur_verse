import 'package:blur_verse/blur_verse.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  BlurVerseController attachedController({
    int units = 8,
    int seed = 1,
    BlurSelectionMode mode = BlurSelectionMode.random,
    int blurLevel = 0,
  }) {
    final controller = BlurVerseController(blurLevel: blurLevel, seed: seed, selectionMode: mode);
    controller.sync(text: 'placeholder', unitCount: units, seed: seed, selectionMode: mode);
    return controller;
  }

  test('negative constructor level is clamped to zero', () {
    final controller = BlurVerseController(blurLevel: -4);
    addTearDown(controller.dispose);
    expect(controller.blurLevel, 0);
    expect(controller.seed, 1);
    expect(controller.selectionMode, BlurSelectionMode.random);
  });

  test('blurMore and blurLess change the level by one unit', () {
    final controller = attachedController();
    addTearDown(controller.dispose);

    expect(controller.blurLevel, 0);
    controller.blurMore();
    expect(controller.blurLevel, 1);
    controller.blurMore();
    expect(controller.blurLevel, 2);
    controller.blurLess();
    expect(controller.blurLevel, 1);
    controller.revealNext();
    expect(controller.blurLevel, 0);
  });

  test('blur level stays inside 0..maxBlurLevel', () {
    final controller = attachedController(units: 3);
    addTearDown(controller.dispose);

    controller.blurLess();
    expect(controller.blurLevel, 0);
    controller.setBlurLevel(99);
    expect(controller.blurLevel, 3);
    controller.blurMore();
    expect(controller.blurLevel, 3);
    controller.setBlurLevel(-2);
    expect(controller.blurLevel, 0);
  });

  test('progressive hiding is a superset as the level rises', () {
    final controller = attachedController(units: 6, seed: 4);
    addTearDown(controller.dispose);

    controller.setBlurLevel(2);
    final first = <int>{
      for (var i = 0; i < controller.unitCount; i++)
        if (controller.isSelected(i)) i,
    };
    controller.blurMore();
    final second = <int>{
      for (var i = 0; i < controller.unitCount; i++)
        if (controller.isSelected(i)) i,
    };
    expect(second.containsAll(first), isTrue);
    expect(second.length, first.length + 1);
  });

  test('every-other and trailing modes select the expected units', () {
    final everyOther = attachedController(units: 6, mode: BlurSelectionMode.everyOther);
    addTearDown(everyOther.dispose);
    everyOther.setBlurLevel(3);
    expect(
      <int>{
        for (var i = 0; i < 6; i++)
          if (everyOther.isSelected(i)) i,
      },
      <int>{0, 2, 4},
    );

    final trailing = attachedController(units: 4, mode: BlurSelectionMode.trailing);
    addTearDown(trailing.dispose);
    trailing.setBlurLevel(2);
    expect(
      <int>{
        for (var i = 0; i < 4; i++)
          if (trailing.isSelected(i)) i,
      },
      <int>{3, 2},
    );
  });

  test('reset and revealAll clear hiding and peeks', () {
    final controller = attachedController();
    addTearDown(controller.dispose);

    controller.setBlurLevel(4);
    final hidden = List<int>.generate(
      controller.unitCount,
      (index) => index,
    ).firstWhere(controller.isSelected);
    controller.peek(hidden);
    expect(controller.isPeeked(hidden), isTrue);

    controller.reset();
    expect(controller.blurLevel, 0);
    expect(controller.peekedIndices, isEmpty);

    controller.setBlurLevel(3);
    controller.revealAll();
    expect(controller.blurLevel, 0);
  });

  test('changing text resets the blur level', () {
    final controller = attachedController();
    addTearDown(controller.dispose);

    controller.setBlurLevel(3);
    controller.sync(
      text: 'new text',
      unitCount: 2,
      seed: 1,
      selectionMode: BlurSelectionMode.random,
    );
    expect(controller.blurLevel, 0);
    expect(controller.unitCount, 2);
  });

  test('sync clamps the level when the unit count shrinks', () {
    final controller = attachedController(seed: 4);
    addTearDown(controller.dispose);
    controller.setBlurLevel(8);
    controller.sync(
      text: 'placeholder',
      unitCount: 3,
      seed: 4,
      selectionMode: BlurSelectionMode.random,
    );
    expect(controller.blurLevel, 3);
  });

  test('peek does not change which units are selected', () {
    final controller = attachedController();
    addTearDown(controller.dispose);
    controller.setBlurLevel(3);
    final hidden = List<int>.generate(
      controller.unitCount,
      (index) => index,
    ).firstWhere(controller.isSelected);

    controller.peek(hidden);
    expect(controller.isSelected(hidden), isTrue);
    expect(controller.isBlurred(hidden), isFalse);
    controller.endPeek(hidden);
    expect(controller.isBlurred(hidden), isTrue);
  });

  test('toggleReveal keeps a unit visible until toggled again', () {
    final controller = attachedController();
    addTearDown(controller.dispose);
    controller.setBlurLevel(4);
    final hidden = List<int>.generate(
      controller.unitCount,
      (index) => index,
    ).firstWhere(controller.isSelected);

    controller.toggleReveal(hidden);
    expect(controller.isBlurred(hidden), isFalse);
    controller.toggleReveal(hidden);
    expect(controller.isBlurred(hidden), isTrue);
  });

  test('invalid peeks and unchanged levels do not throw', () {
    final controller = attachedController(units: 3);
    addTearDown(controller.dispose);
    controller.peek(-1);
    controller.peek(99);
    controller.endPeek(1);
    controller.endPeek();
    controller.toggleReveal(0);
    controller.setBlurLevel(0);
    expect(controller.blurLevel, 0);
  });

  test('listeners are notified for level, peek, and text changes', () {
    final controller = attachedController();
    addTearDown(controller.dispose);
    var notifications = 0;
    controller.addListener(() => notifications += 1);

    controller.blurMore();
    expect(notifications, 1);
    controller.setBlurLevel(1);
    expect(notifications, 1);

    final hidden = List<int>.generate(
      controller.unitCount,
      (index) => index,
    ).firstWhere(controller.isSelected);
    controller.peek(hidden);
    expect(notifications, 2);
    controller.peek(hidden);
    expect(notifications, 2);
    controller.endPeek();
    expect(notifications, 3);
    controller.endPeek();
    expect(notifications, 3);

    controller.sync(
      text: 'placeholder',
      unitCount: 8,
      seed: 1,
      selectionMode: BlurSelectionMode.random,
    );
    expect(notifications, 3);

    controller.sync(
      text: 'changed',
      unitCount: 1,
      seed: 1,
      selectionMode: BlurSelectionMode.random,
      notify: false,
    );
    expect(notifications, 3);
    expect(controller.text, 'changed');
  });

  test('setBlurredFraction maps onto unit counts', () {
    final controller = attachedController(units: 10);
    addTearDown(controller.dispose);
    controller.setBlurredFraction(0.5);
    expect(controller.blurLevel, 5);
    expect(controller.blurredFraction, 0.5);
    expect(controller.change.blurLevel, 5);
  });

  test('empty unit counts report a zero fraction', () {
    final controller = BlurVerseController();
    addTearDown(controller.dispose);
    expect(controller.blurredFraction, 0);
    controller.setBlurredFraction(1);
    expect(controller.blurLevel, 0);
  });
}
