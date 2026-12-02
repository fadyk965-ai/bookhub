import 'package:bookhub2/features/catalog/domain/models/book.dart';
import 'package:bookhub2/features/library/data/repositories/firestore_favorites_repository.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('saves and removes a favorite book for a user', () async {
    final firestore = FakeFirebaseFirestore();
    final repository = FirestoreFavoritesRepository(firestore);
    const book = Book(
      id: 'book-1',
      title: 'Book One',
      titleLower: 'book one',
      author: 'A. Writer',
      authorLower: 'a. writer',
      coverUrl: 'https://example.com/book.jpg',
      price: 250,
      categoryId: 'fiction',
    );

    await repository.addFavorite('user-1', book);
    final favoriteRef = firestore
        .collection('users')
        .doc('user-1')
        .collection('favorites')
        .doc('book-1');
    final favorite = await favoriteRef.get();

    expect(favorite.data(), containsPair('title', 'Book One'));
    expect(favorite.data(), containsPair('author', 'A. Writer'));
    expect(favorite.data(), containsPair('price', 250));
    expect(
      favorite.data(),
      containsPair('coverUrl', 'https://example.com/book.jpg'),
    );
    expect(await repository.watchFavoriteBookIds('user-1').first, {'book-1'});

    await repository.removeFavorite('user-1', 'book-1');
    expect((await favoriteRef.get()).exists, isFalse);
    expect(await repository.watchFavoriteBookIds('user-1').first, isEmpty);
  });
}
