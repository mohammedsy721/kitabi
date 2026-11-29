import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_response.dart';
import '../../../../core/network/dio_client.dart';
import '../models/book_form_payload.dart';
import '../models/book_model.dart';
import '../models/category_model.dart';
import 'books_repository.dart';

/// Production Laravel Sanctum REST API implementation of [BooksRepository].
class RemoteBooksRepository implements BooksRepository {
  RemoteBooksRepository({required DioClient dioClient}) : _dioClient = dioClient;

  final DioClient _dioClient;

  @override
  Future<List<CategoryModel>> getCategories() async {
    final response = await _dioClient.get<dynamic>(ApiEndpoints.categories);
    final items = extractList(response.data, fallbackKey: 'categories');
    return items.map(CategoryModel.fromJson).toList();
  }

  @override
  Future<List<BookModel>> getBooks({int? categoryId, String? search}) async {
    final trimmedSearch = search?.trim();
    final searchParam =
        (trimmedSearch == null || trimmedSearch.isEmpty) ? null : trimmedSearch;
    final response = await _dioClient.get<dynamic>(
      ApiEndpoints.books,
      queryParameters: <String, dynamic>{
        'category_id': ?categoryId,
        'search': ?searchParam,
      },
    );
    final items = extractList(response.data, fallbackKey: 'books');
    return items.map(BookModel.fromJson).toList();
  }

  @override
  Future<BookModel> getBookById(int id) async {
    final response = await _dioClient.get<dynamic>(ApiEndpoints.bookDetail(id));
    final map = extractData(response.data, fallbackKey: 'book');
    return BookModel.fromJson(map);
  }

  @override
  Future<BookModel> addBook(BookFormPayload payload) async {
    final response = await _dioClient.post<dynamic>(
      ApiEndpoints.ownerBooks,
      data: payload.toJson(),
    );
    final map = extractData(response.data, fallbackKey: 'book');
    return BookModel.fromJson(map);
  }

  @override
  Future<BookModel> updateBook(int bookId, BookFormPayload payload) async {
    final response = await _dioClient.put<dynamic>(
      ApiEndpoints.ownerBookDetail(bookId),
      data: payload.toJson(),
    );
    final map = extractData(response.data, fallbackKey: 'book');
    return BookModel.fromJson(map);
  }

  @override
  Future<BookModel> adjustStock(int bookId, int newQuantity) async {
    final response = await _dioClient.patch<dynamic>(
      ApiEndpoints.ownerBookStock(bookId),
      data: <String, dynamic>{
        'available_quantity': newQuantity < 0 ? 0 : newQuantity,
      },
    );
    final map = extractData(response.data, fallbackKey: 'book');
    return BookModel.fromJson(map);
  }
}
