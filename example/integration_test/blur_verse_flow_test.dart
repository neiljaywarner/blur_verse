import 'package:blur_verse_example/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

const bool _demoRecording = bool.fromEnvironment('DEMO_RECORDING');

Future<void> _pause(WidgetTester tester, {int milliseconds = 900}) async {
  if (_demoRecording) {
    await tester.pump(Duration(milliseconds: milliseconds));
  } else {
    await tester.pumpAndSettle();
  }
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('drives blur, peek, reveal, and mode switches', (tester) async {
    await tester.pumpWidget(const BlurVerseExampleApp());
    await tester.pumpAndSettle();
    await _pause(tester, milliseconds: 1400);

    expect(find.text(kSampleReference), findsOneWidget);
    expect(find.text('Blur level 0 of 12'), findsOneWidget);

    for (var i = 0; i < 5; i++) {
      await _tap(tester, find.byKey(const Key('blur-more')));
      await _pause(tester, milliseconds: 1100);
    }
    expect(find.text('Blur level 5 of 12'), findsOneWidget);
    expect(find.byType(ImageFiltered), findsNWidgets(5));

    // Seed 1 hides "is" first, so this tap peeks a blurred word.
    await _tap(tester, find.byKey(const ValueKey<String>('blur-verse-unit-1')));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(ImageFiltered), findsNWidgets(4));
    await _pause(tester, milliseconds: 1800);

    await _tap(tester, find.byKey(const Key('blur-less')));
    await _pause(tester);
    expect(find.text('Blur level 4 of 12'), findsOneWidget);

    await _tap(tester, find.byKey(const Key('reveal-all')));
    await _pause(tester, milliseconds: 1200);
    expect(find.text('Blur level 0 of 12'), findsOneWidget);

    await _tap(tester, find.byKey(const Key('mode-every-other')));
    await _pause(tester);
    await _tap(tester, find.byKey(const Key('blur-more')));
    await _tap(tester, find.byKey(const Key('blur-more')));
    await _pause(tester, milliseconds: 1200);
    expect(find.text('Blur level 2 of 12'), findsOneWidget);

    await _tap(tester, find.byKey(const Key('reveal-all')));
    await _pause(tester);
    await _tap(tester, find.byKey(const Key('mode-trailing')));
    await _pause(tester);
    await _tap(tester, find.byKey(const Key('blur-more')));
    await _tap(tester, find.byKey(const Key('blur-more')));
    await _tap(tester, find.byKey(const Key('blur-more')));
    await _pause(tester, milliseconds: 1200);
    expect(find.text('Blur level 3 of 12'), findsOneWidget);

    await _tap(tester, find.byKey(const Key('first-letter-hint')));
    await _pause(tester);

    await _tap(tester, find.byKey(const Key('unit-line')));
    await _pause(tester);
    expect(find.text('Blur level 0 of 2'), findsOneWidget);
    await _tap(tester, find.byKey(const Key('blur-more')));
    await _pause(tester);
    expect(find.text('Blur level 1 of 2'), findsOneWidget);

    await _tap(tester, find.byKey(const Key('reveal-all')));
    await _pause(tester, milliseconds: 1400);
    expect(find.text('Blur level 0 of 2'), findsOneWidget);

    await _tap(tester, find.byKey(const Key('toggle-theme')));
    await _pause(tester);
    await _tap(tester, find.byKey(const Key('reset')));
    await _pause(tester, milliseconds: 1200);
  });
}
