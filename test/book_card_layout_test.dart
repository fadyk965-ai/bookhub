import 'package:bookhub2/core/widgets/book_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('book card fits a narrow mobile grid tile', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 130,
              height: 260,
              child: BookCard(
                title: 'The Seven Habits of Highly Effective People',
                author: 'Stephen R. Covey',
                price: 290,
                onTap: _noop,
                onAddToCart: _noop,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Add'), findsOneWidget);
  });
}

void _noop() {}
