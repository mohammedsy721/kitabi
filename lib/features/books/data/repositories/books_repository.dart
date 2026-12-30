// واجهة مستودع الكتب والتصنيفات

import '../models/book_form_payload.dart';
import '../models/book_model.dart';
import '../models/category_model.dart';

abstract interface class BooksRepository {
  Future<List<CategoryModel>> getCategories();

  Future<List<BookModel>> getBooks({int? categoryId, String? search});

  Future<BookModel> getBookById(int id);

  Future<BookModel> addBook(BookFormPayload payload);

  Future<BookModel> updateBook(int bookId, BookFormPayload payload);

  Future<BookModel> adjustStock(int bookId, int newQuantity);
}
