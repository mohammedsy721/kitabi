import '../models/book_form_payload.dart';
import '../models/book_model.dart';
import '../models/category_model.dart';

/// Book catalog and category contract shared by mock and Laravel Sanctum
/// remote implementations.
abstract interface class BooksRepository {
  Future<List<CategoryModel>> getCategories();

  Future<List<BookModel>> getBooks({int? categoryId, String? search});

  Future<BookModel> getBookById(int id);

  Future<BookModel> addBook(BookFormPayload payload);

  Future<BookModel> updateBook(int bookId, BookFormPayload payload);

  Future<BookModel> adjustStock(int bookId, int newQuantity);
}
