import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/app/router/app_router.dart';
import '../../../catalog/domain/models/book.dart';
import '../providers/library_providers.dart';

Future<void> toggleBookFavorite({
  required BuildContext context,
  required WidgetRef ref,
  required Book book,
  required bool isFavorite,
}) async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Sign in to save favorite books.'),
        action: SnackBarAction(
          label: 'Sign in',
          onPressed: () => context.push(AppRouter.login),
        ),
      ),
    );
    return;
  }

  try {
    final repository = ref.read(favoritesRepositoryProvider);
    if (isFavorite) {
      await repository.removeFavorite(user.uid, book.id);
    } else {
      await repository.addFavorite(user.uid, book);
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isFavorite ? 'Removed from favorites.' : 'Added to favorites.',
        ),
      ),
    );
  } catch (error) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Could not update favorites: $error')),
    );
  }
}
