import '../../../../core/config/app_config.dart';
import '../../../../core/mock/mock_database.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/api_response.dart';
import '../../../../core/network/dio_client.dart';
import '../../../books/data/models/book_model.dart';

/// Reading shelf favorites contract shared by mock and Laravel REST API
/// implementations.
abstract class FavoritesRepository {
  Future<List<BookModel>> getFavorites();

  Future<bool> toggleFavorite(int bookId);
}

/// Production Laravel Sanctum REST API implementation of [FavoritesRepository].
class RemoteFavoritesRepository implements FavoritesRepository {
  RemoteFavoritesRepository({required DioClient dioClient})
    : _dioClient = dioClient;

  final DioClient _dioClient;

  @override
  Future<List<BookModel>> getFavorites() async {
    final response = await _dioClient.get<dynamic>(ApiEndpoints.favorites);
    final rawList = extractList(response.data, fallbackKey: 'favorites');

    final favorites = <BookModel>[];
    for (final map in rawList) {
      final bookMap = map['book'] is Map && !map.containsKey('title')
          ? Map<String, dynamic>.from(map['book'] as Map)
          : map;
      favorites.add(BookModel.fromJson(bookMap).copyWith(isFavorite: true));
    }
    return favorites;
  }

  @override
  Future<bool> toggleFavorite(int bookId) async {
    final response = await _dioClient.post<dynamic>(
      ApiEndpoints.toggleFavorite(bookId),
    );
    return _extractFavoriteFlag(response.data);
  }

  bool _extractFavoriteFlag(dynamic raw) {
    if (raw is bool) {
      return raw;
    }
    if (raw is Map) {
      final root = Map<String, dynamic>.from(raw);
      final nestedData = root['data'];
      if (nestedData is bool) {
        return nestedData;
      }
      final payload = nestedData is Map
          ? Map<String, dynamic>.from(nestedData)
          : root;
      final dynamic flag =
          payload['is_favorite'] ??
          payload['favorited'] ??
          payload['isFavorite'] ??
          root['is_favorite'] ??
          root['favorited'] ??
          root['isFavorite'];

      if (flag is bool) return flag;
      if (flag is num) return flag != 0;
      if (flag is String) {
        final normalized = flag.trim().toLowerCase();
        if (normalized == 'true' || normalized == '1') return true;
        if (normalized == 'false' || normalized == '0') return false;
      }
    }
    throw const ApiException(
      type: ApiErrorType.unknown,
      message: 'Invalid server response format.',
    );
  }
}

/// In-memory mock implementation of [FavoritesRepository] backed by
/// [MockDatabase].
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
