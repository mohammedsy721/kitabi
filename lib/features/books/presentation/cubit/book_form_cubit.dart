import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/dio_client.dart';
import '../../data/models/book_form_payload.dart';
import '../../data/models/book_model.dart';
import '../../data/repositories/books_repository.dart';
import 'book_form_state.dart';

/// Callback invoked after a book mutation succeeds so the catalog refreshes.
typedef BooksCatalogChangedCallback = Future<void> Function();

/// Coordinates Library Owner book creation, editing, and quick stock updates.
class BookFormCubit extends Cubit<BookFormState> {
  BookFormCubit({
    required BooksRepository booksRepository,
    LocaleCodeProvider? localeProvider,
    BooksCatalogChangedCallback? onCatalogChanged,
  }) : _booksRepository = booksRepository,
       _localeProvider = localeProvider ?? (() => AppConfig.defaultLocaleCode),
       _onCatalogChanged = onCatalogChanged,
       super(const BookFormState());

  final BooksRepository _booksRepository;
  final LocaleCodeProvider _localeProvider;
  final BooksCatalogChangedCallback? _onCatalogChanged;

  Future<BookModel?> addBook(BookFormPayload payload) async {
    return _runMutation(() => _booksRepository.addBook(payload));
  }

  Future<BookModel?> updateBook(int bookId, BookFormPayload payload) async {
    return _runMutation(() => _booksRepository.updateBook(bookId, payload));
  }

  Future<BookModel?> adjustStock(int bookId, int newQuantity) async {
    return _runMutation(() => _booksRepository.adjustStock(bookId, newQuantity));
  }

  void reset() {
    emit(const BookFormState());
  }

  Future<BookModel?> _runMutation(
    Future<BookModel> Function() action,
  ) async {
    if (state.isSubmitting) return null;

    emit(
      state.copyWith(
        status: BookFormStatus.submitting,
        clearError: true,
        clearFieldErrors: true,
        clearSavedBook: true,
      ),
    );

    try {
      final result = await action();
      await _onCatalogChanged?.call();
      if (isClosed) return result;
      emit(
        BookFormState(
          status: BookFormStatus.success,
          savedBook: result,
        ),
      );
      return result;
    } on ApiException catch (error) {
      if (isClosed) return null;
      emit(
        BookFormState(
          status: BookFormStatus.error,
          errorMessage: error.message,
          fieldErrors: error.fieldErrors,
        ),
      );
      return null;
    } catch (_) {
      if (isClosed) return null;
      emit(
        BookFormState(
          status: BookFormStatus.error,
          errorMessage: AppLocalizations.translateForLocale(
            _localeProvider(),
            'error_unknown',
          ),
        ),
      );
      return null;
    }
  }
}
