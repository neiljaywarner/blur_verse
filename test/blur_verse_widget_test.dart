import 'package:blur_verse/blur_verse.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _verse = 'God is our refuge and strength, a very present help in trouble.';

Widget _harness({
  required Widget child,
  Brightness brightness = Brightness.light,
  bool disableAnimations = false,
  TextDirection textDirection = TextDirection.ltr,
  double textScale = 1,
  Size size = const Size(800, 600),
}) {
  return MediaQuery(
    data: MediaQueryData(
      size: size,
      disableAnimations: disableAnimations,
      textScaler: TextScaler.linear(textScale),
    ),
    child: Directionality(
      textDirection: textDirection,
      child: DefaultTextStyle(
        style: TextStyle(
          color: brightness == Brightness.dark ? const Color(0xFFFFFFFF) : const Color(0xFF000000),
          fontSize: 16,
        ),
        child: child,
      ),
    ),
  );
}

int _blurredCount(WidgetTester tester) {
  return tester.widgetList(find.byType(ImageFiltered)).length;
}

Set<int> _selected(BlurVerseController controller) {
  return <int>{
    for (var i = 0; i < controller.unitCount; i++)
      if (controller.isSelected(i)) i,
  };
}

void main() {
  testWidgets('renders clear text at level 0 and blurs at each later level', (tester) async {
    final controller = BlurVerseController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _harness(
        child: BlurVerse(text: _verse, controller: controller),
      ),
    );
    expect(_blurredCount(tester), 0);
    expect(find.text('God'), findsOneWidget);
    expect(controller.unitCount, 12);

    for (var level = 1; level <= controller.maxBlurLevel; level++) {
      controller.setBlurLevel(level);
      await tester.pumpAndSettle();
      expect(_blurredCount(tester), level, reason: 'level $level');
    }
  });

  testWidgets('blur more and blur less update the rendered blur count', (tester) async {
    final controller = BlurVerseController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _harness(
        child: BlurVerse(text: _verse, controller: controller),
      ),
    );
    controller.blurMore();
    controller.blurMore();
    await tester.pumpAndSettle();
    expect(_blurredCount(tester), 2);

    controller.blurLess();
    await tester.pumpAndSettle();
    expect(_blurredCount(tester), 1);
  });

  testWidgets('reset and reveal all restore clear text', (tester) async {
    final controller = BlurVerseController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _harness(
        child: BlurVerse(text: _verse, controller: controller),
      ),
    );
    controller.setBlurLevel(5);
    await tester.pumpAndSettle();
    expect(_blurredCount(tester), 5);

    controller.reset();
    await tester.pumpAndSettle();
    expect(_blurredCount(tester), 0);

    controller.setBlurLevel(4);
    await tester.pumpAndSettle();
    controller.revealAll();
    await tester.pumpAndSettle();
    expect(_blurredCount(tester), 0);
  });

  testWidgets('rebuilds keep the same units blurred', (tester) async {
    final controller = BlurVerseController(seed: 11);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _harness(
        child: BlurVerse(text: _verse, controller: controller),
      ),
    );
    controller.setBlurLevel(5);
    await tester.pumpAndSettle();
    final first = _selected(controller);

    await tester.pumpWidget(
      _harness(
        child: BlurVerse(text: _verse, controller: controller),
      ),
    );
    await tester.pumpAndSettle();
    expect(_selected(controller), first);
    expect(_blurredCount(tester), 5);
  });

  testWidgets('line unit blurs whole lines', (tester) async {
    final controller = BlurVerseController();
    addTearDown(controller.dispose);
    const text = 'God is our refuge and strength,\na very present help in trouble.';

    await tester.pumpWidget(
      _harness(
        child: BlurVerse(text: text, controller: controller, unit: BlurUnit.line),
      ),
    );
    expect(controller.unitCount, 2);
    controller.setBlurLevel(1);
    await tester.pumpAndSettle();
    expect(_blurredCount(tester), 1);
    expect(find.text('God is our refuge and strength,'), findsOneWidget);
  });

  testWidgets('omitted widget seed and mode keep the controller settings', (tester) async {
    final controller = BlurVerseController(seed: 11, selectionMode: BlurSelectionMode.trailing);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _harness(
        child: BlurVerse(text: _verse, controller: controller),
      ),
    );
    await tester.pumpAndSettle();

    expect(controller.seed, 11);
    expect(controller.selectionMode, BlurSelectionMode.trailing);
    controller.setBlurLevel(2);
    await tester.pumpAndSettle();
    expect(controller.isSelected(11), isTrue);
    expect(controller.isSelected(10), isTrue);
    expect(controller.isSelected(0), isFalse);
  });

  testWidgets('explicit widget seed and mode override the controller', (tester) async {
    final controller = BlurVerseController(seed: 11, selectionMode: BlurSelectionMode.trailing);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _harness(
        child: BlurVerse(
          text: _verse,
          controller: controller,
          seed: 3,
          selectionMode: BlurSelectionMode.everyOther,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(controller.seed, 3);
    expect(controller.selectionMode, BlurSelectionMode.everyOther);
    controller.setBlurLevel(3);
    await tester.pumpAndSettle();
    expect(controller.isSelected(0), isTrue);
    expect(controller.isSelected(2), isTrue);
    expect(controller.isSelected(4), isTrue);
    expect(controller.isSelected(1), isFalse);
  });

  testWidgets('trailing mode hides the last words first', (tester) async {
    final controller = BlurVerseController(selectionMode: BlurSelectionMode.trailing);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _harness(
        child: BlurVerse(
          text: _verse,
          controller: controller,
          selectionMode: BlurSelectionMode.trailing,
        ),
      ),
    );
    controller.setBlurLevel(2);
    await tester.pumpAndSettle();
    expect(controller.isSelected(11), isTrue);
    expect(controller.isSelected(10), isTrue);
    expect(controller.isSelected(0), isFalse);
  });

  testWidgets('tap peek reveals a hidden word and then restores the blur', (tester) async {
    final controller = BlurVerseController(seed: 2);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _harness(
        child: BlurVerse(
          text: _verse,
          controller: controller,
          peekDuration: const Duration(milliseconds: 400),
        ),
      ),
    );
    controller.setBlurLevel(controller.maxBlurLevel);
    await tester.pumpAndSettle();
    expect(_blurredCount(tester), controller.maxBlurLevel);

    await tester.tap(find.byKey(const ValueKey<String>('blur-verse-unit-0')));
    await tester.pumpAndSettle();
    expect(controller.isPeeked(0), isTrue);
    expect(_blurredCount(tester), controller.maxBlurLevel - 1);

    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(controller.isPeeked(0), isFalse);
    expect(_blurredCount(tester), controller.maxBlurLevel);
  });

  testWidgets('unmounting ends a timed peek on an external controller', (tester) async {
    final controller = BlurVerseController(seed: 2);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _harness(
        child: BlurVerse(
          text: _verse,
          controller: controller,
          peekDuration: const Duration(seconds: 5),
        ),
      ),
    );
    controller.setBlurLevel(controller.maxBlurLevel);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey<String>('blur-verse-unit-0')));
    await tester.pump();
    expect(controller.isPeeked(0), isTrue);

    await tester.pumpWidget(_harness(child: const SizedBox.shrink()));
    expect(controller.isPeeked(0), isFalse);
  });

  testWidgets('unmounting ends a held peek on an external controller', (tester) async {
    final controller = BlurVerseController(seed: 2);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _harness(
        child: BlurVerse(text: _verse, controller: controller, peekMode: BlurPeekMode.pressAndHold),
      ),
    );
    controller.setBlurLevel(controller.maxBlurLevel);
    await tester.pumpAndSettle();

    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey<String>('blur-verse-unit-0'))),
    );
    await tester.pump();
    expect(controller.isPeeked(0), isTrue);

    await tester.pumpWidget(_harness(child: const SizedBox.shrink()));
    expect(controller.isPeeked(0), isFalse);
    await gesture.up();
  });

  testWidgets('unmounting ends a keyboard hold peek on an external controller', (tester) async {
    final controller = BlurVerseController(seed: 2);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _harness(
        child: BlurVerse(text: _verse, controller: controller, peekMode: BlurPeekMode.pressAndHold),
      ),
    );
    controller.setBlurLevel(controller.maxBlurLevel);
    await tester.pumpAndSettle();

    final unitContext = tester.element(
      find.descendant(
        of: find.byKey(const ValueKey<String>('blur-verse-unit-0')),
        matching: find.byType(GestureDetector),
      ),
    );
    Focus.of(unitContext).requestFocus();
    await tester.pump();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(controller.isPeeked(0), isTrue);

    await tester.pumpWidget(_harness(child: const SizedBox.shrink()));
    expect(controller.isPeeked(0), isFalse);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.space);
  });

  testWidgets('unmounting keeps a persistent tap toggle on an external controller', (tester) async {
    final controller = BlurVerseController(seed: 2);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _harness(
        child: BlurVerse(text: _verse, controller: controller, peekDuration: Duration.zero),
      ),
    );
    controller.setBlurLevel(controller.maxBlurLevel);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey<String>('blur-verse-unit-0')));
    await tester.pump();
    expect(controller.isPeeked(0), isTrue);

    await tester.pumpWidget(_harness(child: const SizedBox.shrink()));
    expect(controller.isPeeked(0), isTrue);
  });

  testWidgets('replacing the controller does not let an old peek timer end the new peek', (
    tester,
  ) async {
    final first = BlurVerseController(seed: 2);
    final second = BlurVerseController(seed: 2);
    addTearDown(first.dispose);
    addTearDown(second.dispose);

    await tester.pumpWidget(
      _harness(
        child: BlurVerse(
          text: _verse,
          controller: first,
          peekDuration: const Duration(milliseconds: 400),
        ),
      ),
    );
    first.setBlurLevel(first.maxBlurLevel);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('blur-verse-unit-0')));
    await tester.pump();
    expect(first.isPeeked(0), isTrue);

    await tester.pumpWidget(
      _harness(
        child: BlurVerse(
          text: _verse,
          controller: second,
          peekDuration: const Duration(milliseconds: 400),
        ),
      ),
    );
    second.setBlurLevel(second.maxBlurLevel);
    await tester.pump();
    second.peek(0);
    await tester.pump();
    expect(second.isPeeked(0), isTrue);

    await tester.pump(const Duration(milliseconds: 400));
    expect(second.isPeeked(0), isTrue);
  });

  testWidgets('changing text cancels an earlier peek timer', (tester) async {
    final controller = BlurVerseController(seed: 2);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _harness(
        child: BlurVerse(
          text: _verse,
          controller: controller,
          peekDuration: const Duration(milliseconds: 400),
        ),
      ),
    );
    controller.setBlurLevel(controller.maxBlurLevel);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('blur-verse-unit-0')));
    await tester.pump();
    expect(controller.isPeeked(0), isTrue);

    await tester.pumpWidget(
      _harness(
        child: BlurVerse(
          text: 'God is our refuge and strength',
          controller: controller,
          peekDuration: const Duration(milliseconds: 400),
        ),
      ),
    );
    controller.setBlurLevel(controller.maxBlurLevel);
    await tester.pump();
    expect(controller.isSelected(0), isTrue);
    controller.peek(0);
    await tester.pump();
    expect(controller.isPeeked(0), isTrue);

    await tester.pump(const Duration(milliseconds: 400));
    expect(controller.isPeeked(0), isTrue);
  });

  testWidgets('tapping a peeked word hides it before the timer ends', (tester) async {
    final controller = BlurVerseController(seed: 2);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _harness(
        child: BlurVerse(
          text: _verse,
          controller: controller,
          peekDuration: const Duration(seconds: 5),
        ),
      ),
    );
    controller.setBlurLevel(controller.maxBlurLevel);
    await tester.pumpAndSettle();

    final word = find.byKey(const ValueKey<String>('blur-verse-unit-0'));
    await tester.tap(word);
    await tester.pump();
    expect(controller.isPeeked(0), isTrue);
    await tester.tap(word);
    await tester.pump();
    expect(controller.isPeeked(0), isFalse);
  });

  testWidgets('zero peek duration toggles a word until tapped again', (tester) async {
    final controller = BlurVerseController(seed: 2);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _harness(
        child: BlurVerse(text: _verse, controller: controller, peekDuration: Duration.zero),
      ),
    );
    controller.setBlurLevel(controller.maxBlurLevel);
    await tester.pumpAndSettle();

    final word = find.byKey(const ValueKey<String>('blur-verse-unit-0'));
    await tester.tap(word);
    await tester.pump();
    expect(controller.isPeeked(0), isTrue);
    await tester.pump(const Duration(seconds: 2));
    expect(controller.isPeeked(0), isTrue);
    await tester.tap(word);
    await tester.pump();
    expect(controller.isPeeked(0), isFalse);
  });

  testWidgets('press and hold reveals a word until release', (tester) async {
    final controller = BlurVerseController(seed: 2);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _harness(
        child: BlurVerse(text: _verse, controller: controller, peekMode: BlurPeekMode.pressAndHold),
      ),
    );
    controller.setBlurLevel(controller.maxBlurLevel);
    await tester.pumpAndSettle();

    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey<String>('blur-verse-unit-0'))),
    );
    await tester.pump();
    expect(controller.isPeeked(0), isTrue);

    await gesture.up();
    await tester.pump();
    expect(controller.isPeeked(0), isFalse);
  });

  testWidgets('long press peeks while held in tap mode', (tester) async {
    final controller = BlurVerseController(seed: 2);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _harness(
        child: BlurVerse(text: _verse, controller: controller),
      ),
    );
    controller.setBlurLevel(controller.maxBlurLevel);
    await tester.pumpAndSettle();

    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey<String>('blur-verse-unit-0'))),
    );
    await tester.pump(const Duration(milliseconds: 600));
    expect(controller.isPeeked(0), isTrue);
    await gesture.up();
    await tester.pump();
    expect(controller.isPeeked(0), isFalse);
  });

  testWidgets('disabled peek ignores taps', (tester) async {
    final controller = BlurVerseController(seed: 2);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _harness(
        child: BlurVerse(text: _verse, controller: controller, peekMode: BlurPeekMode.disabled),
      ),
    );
    controller.setBlurLevel(controller.maxBlurLevel);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('blur-verse-unit-0')));
    await tester.pump();
    expect(controller.isPeeked(0), isFalse);
  });

  testWidgets('changing text resets blur state', (tester) async {
    final controller = BlurVerseController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _harness(
        child: BlurVerse(text: _verse, controller: controller),
      ),
    );
    controller.setBlurLevel(3);
    await tester.pumpAndSettle();
    expect(controller.blurLevel, 3);

    await tester.pumpWidget(
      _harness(
        child: BlurVerse(text: 'God is our refuge', controller: controller),
      ),
    );
    await tester.pumpAndSettle();
    expect(controller.blurLevel, 0);
    expect(_blurredCount(tester), 0);
  });

  testWidgets('empty text renders nothing', (tester) async {
    await tester.pumpWidget(_harness(child: const BlurVerse(text: '')));
    expect(find.byType(BlurVerse), findsOneWidget);
    expect(find.byType(Text), findsNothing);
  });

  testWidgets('inherits DefaultTextStyle theming for light and dark text', (tester) async {
    Future<void> pumpThemed(Color color) async {
      await tester.pumpWidget(
        _harness(
          brightness: color.computeLuminance() > 0.5 ? Brightness.dark : Brightness.light,
          child: DefaultTextStyle(
            style: TextStyle(color: color, fontSize: 20, fontWeight: FontWeight.w600),
            child: const BlurVerse(text: 'God is our refuge'),
          ),
        ),
      );
    }

    await pumpThemed(const Color(0xFF102030));
    final lightText = tester.widget<Text>(find.text('God'));
    expect(lightText.style?.color, const Color(0xFF102030));
    expect(lightText.style?.fontSize, 20);
    expect(lightText.style?.fontWeight, FontWeight.w600);

    await pumpThemed(const Color(0xFFF2F2F2));
    final darkText = tester.widget<Text>(find.text('God'));
    expect(darkText.style?.color, const Color(0xFFF2F2F2));
  });

  testWidgets('works in dark brightness and with larger text scale', (tester) async {
    final controller = BlurVerseController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _harness(
        brightness: Brightness.dark,
        textScale: 1.8,
        child: BlurVerse(
          text: _verse,
          controller: controller,
          style: const TextStyle(color: Color(0xFFF5F5F5), fontSize: 22),
        ),
      ),
    );
    controller.setBlurLevel(2);
    await tester.pumpAndSettle();
    expect(_blurredCount(tester), 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('large text in a narrow width does not overflow', (tester) async {
    final controller = BlurVerseController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _harness(
        textScale: 2.4,
        size: const Size(220, 640),
        child: Center(
          child: SizedBox(
            width: 220,
            child: BlurVerse(text: _verse, controller: controller),
          ),
        ),
      ),
    );
    controller.setBlurLevel(6);
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(BlurVerse)).width, 220);
    expect(tester.takeException(), isNull);
    expect(_blurredCount(tester), 6);
  });

  testWidgets('RTL text still renders and blurs', (tester) async {
    final controller = BlurVerseController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _harness(
        textDirection: TextDirection.rtl,
        child: BlurVerse(text: 'alpha beta gamma', controller: controller),
      ),
    );
    controller.setBlurLevel(1);
    await tester.pumpAndSettle();
    expect(_blurredCount(tester), 1);
  });

  testWidgets('hidden words are omitted from semantics by default', (tester) async {
    final controller = BlurVerseController();
    addTearDown(controller.dispose);
    final handle = tester.ensureSemantics();

    await tester.pumpWidget(
      _harness(
        child: BlurVerse(text: 'God is our refuge', controller: controller),
      ),
    );
    controller.setBlurLevel(controller.maxBlurLevel);
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('Hidden word'), findsWidgets);
    expect(find.bySemanticsLabel('God'), findsNothing);
    handle.dispose();
  });

  testWidgets('semantics can optionally expose hidden text', (tester) async {
    final controller = BlurVerseController();
    addTearDown(controller.dispose);
    final handle = tester.ensureSemantics();

    await tester.pumpWidget(
      _harness(
        child: BlurVerse(
          text: 'God is our refuge',
          controller: controller,
          revealHiddenTextInSemantics: true,
        ),
      ),
    );
    controller.setBlurLevel(controller.maxBlurLevel);
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('God'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('line semantics use the hidden line label', (tester) async {
    final controller = BlurVerseController();
    addTearDown(controller.dispose);
    final handle = tester.ensureSemantics();

    await tester.pumpWidget(
      _harness(
        child: BlurVerse(
          text: 'God is our refuge\nand strength',
          controller: controller,
          unit: BlurUnit.line,
        ),
      ),
    );
    controller.setBlurLevel(2);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Hidden line'), findsWidgets);
    handle.dispose();
  });

  testWidgets('reduced motion skips blur animation', (tester) async {
    final controller = BlurVerseController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _harness(
        disableAnimations: true,
        child: BlurVerse(text: _verse, controller: controller),
      ),
    );
    controller.setBlurLevel(3);
    await tester.pump();
    expect(_blurredCount(tester), 3);
  });

  testWidgets('standalone widget owns its controller and honors blurredFraction', (tester) async {
    await tester.pumpWidget(
      _harness(child: const BlurVerse(text: _verse, blurredFraction: 0.5, seed: 5)),
    );
    await tester.pumpAndSettle();
    expect(_blurredCount(tester), 6);
  });

  testWidgets('standalone fraction updates rebuild the blur count', (tester) async {
    await tester.pumpWidget(
      _harness(child: const BlurVerse(text: _verse, blurredFraction: 0.25, seed: 5)),
    );
    await tester.pumpAndSettle();
    expect(_blurredCount(tester), 3);

    await tester.pumpWidget(
      _harness(child: const BlurVerse(text: _verse, blurredFraction: 0.75, seed: 5)),
    );
    await tester.pumpAndSettle();
    expect(_blurredCount(tester), 9);
  });

  testWidgets('keepFirstLetter still blurs the remainder of hidden words', (tester) async {
    final controller = BlurVerseController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _harness(
        child: BlurVerse(text: 'God is our refuge', controller: controller, keepFirstLetter: true),
      ),
    );
    controller.setBlurLevel(controller.maxBlurLevel);
    await tester.pumpAndSettle();
    expect(find.text('G'), findsWidgets);
    expect(_blurredCount(tester), greaterThan(0));
  });

  testWidgets('onChanged reports blur level updates', (tester) async {
    final controller = BlurVerseController();
    addTearDown(controller.dispose);
    BlurVerseChange? lastChange;

    await tester.pumpWidget(
      _harness(
        child: BlurVerse(
          text: _verse,
          controller: controller,
          onChanged: (change) => lastChange = change,
        ),
      ),
    );
    controller.blurMore();
    await tester.pump();
    expect(lastChange?.blurLevel, 1);
  });

  testWidgets('onChanged reports a text-driven blur reset', (tester) async {
    final controller = BlurVerseController();
    addTearDown(controller.dispose);
    BlurVerseChange? lastChange;

    await tester.pumpWidget(
      _harness(
        child: BlurVerse(
          text: _verse,
          controller: controller,
          onChanged: (change) => lastChange = change,
        ),
      ),
    );
    controller.setBlurLevel(4);
    await tester.pump();
    expect(lastChange?.blurLevel, 4);

    await tester.pumpWidget(
      _harness(
        child: BlurVerse(
          text: 'God is our refuge',
          controller: controller,
          onChanged: (change) => lastChange = change,
        ),
      ),
    );
    await tester.pump();
    expect(controller.blurLevel, 0);
    expect(lastChange?.blurLevel, 0);
    expect(lastChange?.maxBlurLevel, 4);
  });

  testWidgets('onChanged reports an internal blurredFraction update', (tester) async {
    BlurVerseChange? lastChange;

    await tester.pumpWidget(
      _harness(
        child: BlurVerse(
          text: _verse,
          blurredFraction: 0.25,
          onChanged: (change) => lastChange = change,
        ),
      ),
    );
    await tester.pumpAndSettle();
    lastChange = null;

    await tester.pumpWidget(
      _harness(
        child: BlurVerse(
          text: _verse,
          blurredFraction: 0.75,
          onChanged: (change) => lastChange = change,
        ),
      ),
    );
    await tester.pump();
    expect(lastChange?.blurredFraction, closeTo(0.75, 0.01));
    expect(lastChange?.blurLevel, 9);
  });

  testWidgets('removing an external controller reapplies blurredFraction', (tester) async {
    final external = BlurVerseController();
    addTearDown(external.dispose);

    await tester.pumpWidget(
      _harness(
        child: BlurVerse(text: _verse, controller: external, blurredFraction: 0.5),
      ),
    );
    await tester.pumpAndSettle();
    expect(_blurredCount(tester), 0);

    await tester.pumpWidget(_harness(child: const BlurVerse(text: _verse, blurredFraction: 0.5)));
    await tester.pumpAndSettle();
    expect(_blurredCount(tester), 6);
  });

  testWidgets('replacing an internal controller with an external one works', (tester) async {
    final external = BlurVerseController();
    addTearDown(external.dispose);

    await tester.pumpWidget(_harness(child: const BlurVerse(text: _verse, blurredFraction: 0.5)));
    await tester.pumpAndSettle();
    expect(_blurredCount(tester), 6);

    await tester.pumpWidget(
      _harness(
        child: BlurVerse(text: _verse, controller: external),
      ),
    );
    await tester.pumpAndSettle();
    external.setBlurLevel(2);
    await tester.pumpAndSettle();
    expect(_blurredCount(tester), 2);
  });

  testWidgets('semantics tap reveals and hides a blurred word', (tester) async {
    final controller = BlurVerseController(seed: 2);
    addTearDown(controller.dispose);
    final handle = tester.ensureSemantics();

    await tester.pumpWidget(
      _harness(
        child: BlurVerse(text: _verse, controller: controller, peekDuration: Duration.zero),
      ),
    );
    controller.setBlurLevel(controller.maxBlurLevel);
    await tester.pumpAndSettle();

    tester.semantics.tap(find.semantics.byLabel('Hidden word').first);
    await tester.pump();
    expect(controller.peekedIndices, isNotEmpty);

    final revealed = controller.peekedIndices.first;
    final revealedWord = _verse.split(' ')[revealed];
    tester.semantics.tap(find.semantics.byLabel(revealedWord).first);
    await tester.pump();
    expect(controller.isPeeked(revealed), isFalse);
    handle.dispose();
  });

  testWidgets('unrelated keys do not peek a focused word', (tester) async {
    final controller = BlurVerseController(seed: 2);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _harness(
        child: BlurVerse(text: _verse, controller: controller),
      ),
    );
    controller.setBlurLevel(controller.maxBlurLevel);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('blur-verse-unit-0')));
    await tester.pump();
    controller.endPeek();
    await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
    await tester.pump();
    expect(controller.isPeeked(0), isFalse);
  });

  testWidgets('explicit textDirection is honored', (tester) async {
    await tester.pumpWidget(
      _harness(
        child: const BlurVerse(text: 'God is our refuge', textDirection: TextDirection.rtl),
      ),
    );
    expect(find.text('God'), findsOneWidget);
  });

  testWidgets('keyboard activation peeks a focused hidden word', (tester) async {
    final controller = BlurVerseController(seed: 2);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _harness(
        child: BlurVerse(
          text: _verse,
          controller: controller,
          peekDuration: const Duration(milliseconds: 300),
        ),
      ),
    );
    controller.setBlurLevel(controller.maxBlurLevel);
    await tester.pumpAndSettle();

    final unitContext = tester.element(
      find.descendant(
        of: find.byKey(const ValueKey<String>('blur-verse-unit-0')),
        matching: find.byType(GestureDetector),
      ),
    );
    Focus.of(unitContext).requestFocus();
    await tester.pump();

    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(controller.isPeeked(0), isTrue);

    controller.endPeek();
    await tester.pump();
    Focus.of(unitContext).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(controller.isPeeked(0), isTrue);
  });

  testWidgets('keyboard activation reveals a word while held in press-and-hold mode', (
    tester,
  ) async {
    final controller = BlurVerseController(seed: 2);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _harness(
        child: BlurVerse(text: _verse, controller: controller, peekMode: BlurPeekMode.pressAndHold),
      ),
    );
    controller.setBlurLevel(controller.maxBlurLevel);
    await tester.pumpAndSettle();

    final unitContext = tester.element(
      find.descendant(
        of: find.byKey(const ValueKey<String>('blur-verse-unit-0')),
        matching: find.byType(GestureDetector),
      ),
    );
    Focus.of(unitContext).requestFocus();
    await tester.pump();

    await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(controller.isPeeked(0), isTrue);

    await tester.sendKeyUpEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(controller.isPeeked(0), isFalse);
  });

  testWidgets('semantics hide clears a tap-toggled reveal', (tester) async {
    final controller = BlurVerseController(seed: 2);
    addTearDown(controller.dispose);
    final handle = tester.ensureSemantics();

    await tester.pumpWidget(
      _harness(
        child: BlurVerse(text: _verse, controller: controller, peekDuration: Duration.zero),
      ),
    );
    controller.setBlurLevel(controller.maxBlurLevel);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey<String>('blur-verse-unit-0')));
    await tester.pump();
    expect(controller.isPeeked(0), isTrue);

    tester.semantics.tap(find.semantics.byLabel('God').first);
    await tester.pump();
    expect(controller.isPeeked(0), isFalse);
    handle.dispose();
  });
}
