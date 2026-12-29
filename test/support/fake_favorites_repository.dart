import 'package:kitabi/core/config/app_config.dart';
import 'package:kitabi/core/network/dio_client.dart';
import 'package:kitabi/features/books/data/models/book_model.dart';
import 'package:kitabi/features/favorites/data/repositories/favorites_repository.dart';

import 'test_memory_store.dart';

/// Test-only in-memory [FavoritesRepository] double backed by [MockDatabase].
class MockFavoritesRepository implements FavoritesRepository {
  MockFavoritesRepository({
    MockDatabase? database,
    LocaleCodeProvider? localeProvider,
    this.simulatedDelay = const Duration(milliseconds: 400),
  }) : _database = database ?? MockDatabase.instance,
       localeProvider = localeProvider ?? (() => AppConfig.defaultLocaleCode) {
    _database.ensureSeeded();
  }

  final MockDatabase _database;
  final LocaleCodeProvider localeProvider;
  final Duration simulatedDelay;

  @override
  Future<List<BookModel>> getFavorites() async {
    _database.ensureSeeded();
    await Future<void>.delayed(simulatedDelay);

    final favoriteIds = _database.favoriteBookIds.value;
    return _database.books.value
        .map(BookModel.fromJson)
        .where((book) => favoriteIds.contains(book.id))
        .map((book) => book.copyWith(isFavorite: true))
        .toList();
  }

  @override
  Future<bool> toggleFavorite(int bookId) async {
    _database.ensureSeeded();
    await Future<void>.delayed(simulatedDelay);

    final updated = Set<int>.from(_database.favoriteBookIds.value);
    final bool isNowFavorite;
    if (updated.contains(bookId)) {
      updated.remove(bookId);
      isNowFavorite = false;
    } else {
      updated.add(bookId);
      isNowFavorite = true;
    }
    _database.favoriteBookIds.value = updated;
    return isNowFavorite;
  }
}
