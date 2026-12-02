import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../catalog/domain/models/book.dart';

class FirestoreFavoritesRepository {
  FirestoreFavoritesRepository(this._firestore);

  final FirebaseFirestore _firestore;

  Stream<Set<String>> watchFavoriteBookIds(String uid) {
    if (uid.isEmpty) {
      throw ArgumentError.value(uid, 'uid', 'User ID cannot be empty.');
    }

    return _firestore
        .collection('users')
        .doc(uid)
        .collection('favorites')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map((document) => document.id).toSet(),
        );
  }

  Future<void> addFavorite(String uid, Book book) {
    if (uid.isEmpty) {
      throw ArgumentError.value(uid, 'uid', 'User ID cannot be empty.');
    }
    if (book.id.isEmpty) {
      throw ArgumentError.value(book.id, 'book.id', 'Book ID cannot be empty.');
    }

    return _firestore
        .collection('users')
        .doc(uid)
        .collection('favorites')
        .doc(book.id)
        .set({
          'title': book.title,
          'author': book.author,
          'price': book.price,
          'coverUrl': book.coverUrl,
          'addedAt': FieldValue.serverTimestamp(),
        });
  }

  Future<void> removeFavorite(String uid, String bookId) {
    if (uid.isEmpty) {
      throw ArgumentError.value(uid, 'uid', 'User ID cannot be empty.');
    }
    if (bookId.isEmpty) {
      throw ArgumentError.value(bookId, 'bookId', 'Book ID cannot be empty.');
    }

    return _firestore
        .collection('users')
        .doc(uid)
        .collection('favorites')
        .doc(bookId)
        .delete();
  }
}
