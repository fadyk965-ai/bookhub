import 'package:bookhub2/core/widgets/book_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('favorite action does not open the book details', (tester) async {
    var favoriteTaps = 0;
    var bookTaps = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 184,
            height: 300,
            child: BookCard(
              title: 'Book One',
              author: 'A. Writer',
              price: 250,
              onTap: () => bookTaps++,
              onFavoriteTap: () => favoriteTaps++,
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byTooltip('Add to favorites'));

    expect(favoriteTaps, 1);
    expect(bookTaps, 0);
  });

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
