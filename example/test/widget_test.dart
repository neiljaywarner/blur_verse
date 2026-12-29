import 'package:blur_verse_example/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('example opens Psalm 46:1 and blur more hides a word', (tester) async {
    await tester.pumpWidget(const BlurVerseExampleApp());
    await tester.pumpAndSettle();

    expect(find.text(kSampleReference), findsOneWidget);
    expect(find.textContaining('God'), findsWidgets);
    expect(find.byKey(const Key('blur-level')), findsOneWidget);
    expect(find.text('Blur level 0 of 12'), findsOneWidget);

    await tester.tap(find.byKey(const Key('blur-more')));
    await tester.pumpAndSettle();
    expect(find.text('Blur level 1 of 12'), findsOneWidget);
  });
}
