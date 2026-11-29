import 'package:equatable/equatable.dart';

import '../../data/models/book_model.dart';

/// Submission lifecycle states for adding, editing, or restocking a book.
enum BookFormStatus {
  initial,
  submitting,
  success,
  error,
}

/// Immutable state emitted by [BookFormCubit].
class BookFormState extends Equatable {
  const BookFormState({
    this.status = BookFormStatus.initial,
    this.savedBook,
    this.errorMessage,
    this.fieldErrors,
  });

  final BookFormStatus status;
  final BookModel? savedBook;
  final String? errorMessage;
  final Map<String, List<String>>? fieldErrors;

  bool get isSubmitting => status == BookFormStatus.submitting;

  String? fieldError(String field) {
    final errors = fieldErrors?[field];
    if (errors == null || errors.isEmpty) return null;
    return errors.first;
  }

  BookFormState copyWith({
    BookFormStatus? status,
    BookModel? savedBook,
    bool clearSavedBook = false,
    String? errorMessage,
    bool clearError = false,
    Map<String, List<String>>? fieldErrors,
    bool clearFieldErrors = false,
  }) {
    return BookFormState(
      status: status ?? this.status,
      savedBook: clearSavedBook ? null : (savedBook ?? this.savedBook),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      fieldErrors: clearFieldErrors ? null : (fieldErrors ?? this.fieldErrors),
    );
  }

  @override
  List<Object?> get props => [status, savedBook, errorMessage, fieldErrors];
}
