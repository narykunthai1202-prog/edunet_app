import 'package:edunest_app/features/faq/domain/entities/faq_item.dart';
import 'package:edunest_app/features/faq/presentation/components/faq_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('FAQ tile paints expansion ink on its own Material', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FaqTile(
            item: FaqItem(
              id: 'faq',
              question: 'How does this work?',
              answer: 'This is an example answer.',
              category: 'General',
            ),
            onVote: (_) async {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);

    await tester.tap(find.text('How does this work?'));
    await tester.pumpAndSettle();

    expect(find.text('This is an example answer.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
