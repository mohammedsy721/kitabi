// مستودع الكتب المرتبط بالباك اند مع رفع الغلاف

import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_response.dart';
import '../../../../core/network/dio_client.dart';
import '../models/book_form_payload.dart';
import '../models/book_model.dart';
import '../models/category_model.dart';
import 'books_repository.dart';

class RemoteBooksRepository implements BooksRepository {
  RemoteBooksRepository({required DioClient dioClient})
    : _dioClient = dioClient;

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
    final searchParam = (trimmedSearch == null || trimmedSearch.isEmpty)
        ? null
        : trimmedSearch;
    final response = await _dioClient.get<dynamic>(
      ApiEndpoints.books,
      queryParameters: <String, dynamic>{
        'category_id': ?categoryId,
        'search': ?searchParam,
        'per_page': 100,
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
    final data = await _buildRequestBody(payload);
    final response = await _dioClient.post<dynamic>(
      ApiEndpoints.ownerBooks,
      data: data,
    );
    final map = extractData(response.data, fallbackKey: 'book');
    return BookModel.fromJson(map);
  }

  @override
  Future<BookModel> updateBook(int bookId, BookFormPayload payload) async {
    final coverPath = payload.normalizedCoverUrl;
    final isLocalUpload =
        !kIsWeb && coverPath != null && AppConfig.isLocalFilePath(coverPath);

    final Response<dynamic> response;
    if (isLocalUpload) {
      final formData = await _buildMultipartPayload(
        payload,
        localCoverPath: coverPath,
        methodOverride: 'PUT',
      );
      response = await _dioClient.post<dynamic>(
        ApiEndpoints.ownerBookDetail(bookId),
        data: formData,
      );
    } else {
      response = await _dioClient.put<dynamic>(
        ApiEndpoints.ownerBookDetail(bookId),
        data: payload.toJson(),
      );
    }
    final map = extractData(response.data, fallbackKey: 'book');
    return BookModel.fromJson(map);
  }

  Future<dynamic> _buildRequestBody(BookFormPayload payload) async {
    final coverPath = payload.normalizedCoverUrl;
    if (!kIsWeb && coverPath != null && AppConfig.isLocalFilePath(coverPath)) {
      return _buildMultipartPayload(payload, localCoverPath: coverPath);
    }
    return payload.toJson();
  }

  // تجهيز FormData لرفع صورة غلاف الكتاب من الجهاز
  Future<FormData> _buildMultipartPayload(
    BookFormPayload payload, {
    required String localCoverPath,
    String? methodOverride,
  }) async {
    final fields = Map<String, dynamic>.from(payload.toJson())
      ..remove('cover_url');
    if (methodOverride != null) {
      fields['_method'] = methodOverride;
    }

    final resolvedPath = AppConfig.toLocalFilePath(localCoverPath);
    final file = File(resolvedPath);
    if (await file.exists()) {
      fields['cover_image'] = await MultipartFile.fromFile(resolvedPath);
    }
    return FormData.fromMap(fields);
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
