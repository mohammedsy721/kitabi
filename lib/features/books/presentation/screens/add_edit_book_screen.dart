import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/kitabi_widgets.dart';
import '../../data/models/book_form_payload.dart';
import '../../data/models/book_model.dart';
import '../../data/models/category_model.dart';
import '../../data/repositories/books_repository.dart';
import '../cubit/book_form_cubit.dart';
import '../cubit/books_cubit.dart';
import '../cubit/books_state.dart';
import '../widgets/live_book_preview_card.dart';

/// Library Owner screen for adding a new book or editing an existing book with
/// live shelf preview, category selection, pricing, stock count, and cover URL.
class AddEditBookScreen extends StatefulWidget {
  const AddEditBookScreen({
    super.key,
    this.bookId,
    this.initialBook,
  });

  final int? bookId;
  final BookModel? initialBook;

  bool get isEditMode => bookId != null || initialBook != null;

  @override
  State<AddEditBookScreen> createState() => _AddEditBookScreenState();
}

class _AddEditBookScreenState extends State<AddEditBookScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleController;
  late final TextEditingController _authorController;
  late final TextEditingController _quantityController;
  late final TextEditingController _priceController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _coverUrlController;

  int? _selectedCategoryId;
  String? _categoryError;
  bool _isHydratingBook = false;
  BookModel? _resolvedBook;

  @override
  void initState() {
    super.initState();
    _resolvedBook = widget.initialBook;
    _titleController = TextEditingController(text: _resolvedBook?.title ?? '');
    _authorController = TextEditingController(
      text: _resolvedBook?.author ?? '',
    );
    _quantityController = TextEditingController(
      text: _resolvedBook != null ? '${_resolvedBook!.availableQuantity}' : '1',
    );
    _priceController = TextEditingController(
      text: _resolvedBook != null
          ? _resolvedBook!.price.toStringAsFixed(2)
          : '5.00',
    );
    _descriptionController = TextEditingController(
      text: _resolvedBook?.description ?? '',
    );
    _coverUrlController = TextEditingController(
      text: _resolvedBook?.coverUrl ?? '',
    );
    _selectedCategoryId = _resolvedBook?.categoryId;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _bootstrapData();
      }
    });
  }

  Future<void> _bootstrapData() async {
    final booksCubit = context.read<BooksCubit>();
    if (booksCubit.state is BooksInitial) {
      await booksCubit.loadCatalog();
      if (!mounted) return;
    }

    if (widget.isEditMode && _resolvedBook == null && widget.bookId != null) {
      final cached = booksCubit.findCachedBookById(widget.bookId!);
      if (cached != null) {
        _populateFromBook(cached);
      } else {
        setState(() => _isHydratingBook = true);
        final fetched = await booksCubit.getBookById(widget.bookId!);
        if (!mounted) return;
        setState(() => _isHydratingBook = false);
        if (fetched != null) {
          _populateFromBook(fetched);
        }
      }
    }

    if (_selectedCategoryId == null) {
      final categories = _extractCategories(booksCubit.state);
      if (categories.isNotEmpty) {
        setState(() => _selectedCategoryId = categories.first.id);
      }
    }
  }

  void _populateFromBook(BookModel book) {
    setState(() {
      _resolvedBook = book;
      _titleController.text = book.title;
      _authorController.text = book.author;
      _quantityController.text = '${book.availableQuantity}';
      _priceController.text = book.price.toStringAsFixed(2);
      _descriptionController.text = book.description;
      _coverUrlController.text = book.coverUrl ?? '';
      _selectedCategoryId = book.categoryId;
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _authorController.dispose();
    _quantityController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    _coverUrlController.dispose();
    super.dispose();
  }

  List<CategoryModel> _extractCategories(BooksState state) {
    return switch (state) {
      BooksLoaded(:final categories) => categories,
      BooksLoading(:final categories) => categories,
      BooksError(:final categories) => categories,
      BooksInitial() => const <CategoryModel>[],
    };
  }

  CategoryModel? _findSelectedCategory(List<CategoryModel> categories) {
    for (final category in categories) {
      if (category.id == _selectedCategoryId) {
        return category;
      }
    }
    return categories.isNotEmpty ? categories.first : null;
  }

  void _stepQuantity(int delta) {
    final current = int.tryParse(_quantityController.text.trim()) ?? 0;
    final next = (current + delta).clamp(0, 9999);
    setState(() {
      _quantityController.text = '$next';
    });
  }

  Future<void> _submitForm(BuildContext formContext) async {
    FocusScope.of(formContext).unfocus();
    final l10n = formContext.l10n;

    if (_selectedCategoryId == null || _selectedCategoryId! <= 0) {
      setState(() => _categoryError = l10n.bookFormErrCategoryRequired);
    } else if (_categoryError != null) {
      setState(() => _categoryError = null);
    }

    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid || _selectedCategoryId == null || _selectedCategoryId! <= 0) {
      return;
    }

    final payload = BookFormPayload(
      title: _titleController.text.trim(),
      author: _authorController.text.trim(),
      categoryId: _selectedCategoryId!,
      availableQuantity: int.parse(_quantityController.text.trim()),
      price: double.parse(_priceController.text.trim()),
      description: _descriptionController.text.trim(),
      coverUrl: _coverUrlController.text.trim(),
    );

    final cubit = formContext.read<BookFormCubit>();
    final saved = widget.isEditMode
        ? await cubit.updateBook(
            _resolvedBook?.id ?? widget.bookId!,
            payload,
          )
        : await cubit.addBook(payload);

    if (!mounted || saved == null) return;

    final palette = context.kitabiColors;
    final messenger = ScaffoldMessenger.of(context);
    final successText = widget.isEditMode
        ? l10n.bookFormUpdatedSuccess(saved.title)
        : l10n.bookFormAddedSuccess(saved.title);

    if (context.canPop()) {
      context.pop(saved);
    } else {
      context.go(AppRoutes.home);
    }

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: palette.success,
          content: Row(
            children: [
              Icon(
                PhosphorIconsRegular.checkCircle,
                size: 18,
                color: palette.warmIvory,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  successText,
                  style: TextStyle(
                    color: palette.warmIvory,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final booksRepository = context.read<BooksRepository>();
    final booksCubit = context.read<BooksCubit>();

    return BlocProvider<BookFormCubit>(
      create: (_) => BookFormCubit(
        booksRepository: booksRepository,
        onCatalogChanged: () => booksCubit.refreshCatalog(),
      ),
      child: Builder(
        builder: (formContext) {
          final palette = formContext.kitabiColors;
          final theme = Theme.of(formContext);
          final l10n = formContext.l10n;
          final locale = Localizations.localeOf(formContext);

          final booksState = formContext.watch<BooksCubit>().state;
          final categories = _extractCategories(booksState);
          final activeCategory = _findSelectedCategory(categories);
          final formState = formContext.watch<BookFormCubit>().state;

          final previewQty =
              int.tryParse(_quantityController.text.trim()) ?? 0;
          final previewPrice =
              double.tryParse(_priceController.text.trim()) ?? 0.0;

          return Scaffold(
            appBar: AppBar(
              leading: IconButton(
                onPressed: () {
                  if (formContext.canPop()) {
                    formContext.pop();
                  } else {
                    formContext.go(AppRoutes.home);
                  }
                },
                icon: const BackButtonIcon(),
                tooltip: l10n.commonClose,
              ),
              title: Text(
                widget.isEditMode
                    ? l10n.bookFormEditTitle
                    : l10n.bookFormAddTitle,
              ),
            ),
            body: DecoratedBox(
              decoration: BoxDecoration(gradient: palette.warmPaperGradient),
              child: _isHydratingBook
                  ? ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        KitabiShimmer.box(height: 150),
                        const SizedBox(height: 16),
                        KitabiShimmer.box(height: 360),
                      ],
                    )
                  : Form(
                      key: _formKey,
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              widget.isEditMode
                                  ? l10n.bookFormSubtitleEdit
                                  : l10n.bookFormSubtitleAdd,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: palette.mutedSepia,
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Live preview header + card
                            Row(
                              children: [
                                Icon(
                                  PhosphorIconsRegular.eye,
                                  size: 17,
                                  color: palette.espressoBrown,
                                ),
                                const SizedBox(width: 7),
                                Text(
                                  l10n.bookFormPreviewHeading,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    color: palette.espressoBrown,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            LiveBookPreviewCard(
                              key: const ValueKey('book-form-live-preview'),
                              title: _titleController.text,
                              author: _authorController.text,
                              category: activeCategory,
                              availableQuantity: previewQty < 0 ? 0 : previewQty,
                              price: previewPrice < 0 ? 0 : previewPrice,
                              coverUrl: _coverUrlController.text,
                            ),

                            const SizedBox(height: 18),
                            KitabiCard(
                              animateEntrance: false,
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        PhosphorIconsRegular.bookOpen,
                                        size: 18,
                                        color: palette.espressoBrown,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          l10n.bookFormDetailsHeading,
                                          style: theme.textTheme.titleMedium
                                              ?.copyWith(
                                            color: palette.deepInk,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 14),
                                  KitabiTextField(
                                    key: const ValueKey('book-form-title-field'),
                                    controller: _titleController,
                                    labelText: l10n.bookFormTitleLabel,
                                    hintText: l10n.bookFormTitleHint,
                                    errorText: formState.fieldError('title'),
                                    prefixIcon: PhosphorIconsRegular.bookBookmark,
                                    enabled: !formState.isSubmitting,
                                    textInputAction: TextInputAction.next,
                                    onChanged: (_) => setState(() {}),
                                    validator: (value) {
                                      if (value == null ||
                                          value.trim().isEmpty) {
                                        return l10n.bookFormErrTitleRequired;
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 12),
                                  KitabiTextField(
                                    key: const ValueKey(
                                      'book-form-author-field',
                                    ),
                                    controller: _authorController,
                                    labelText: l10n.bookFormAuthorLabel,
                                    hintText: l10n.bookFormAuthorHint,
                                    errorText: formState.fieldError('author'),
                                    prefixIcon: PhosphorIconsRegular.user,
                                    enabled: !formState.isSubmitting,
                                    textInputAction: TextInputAction.next,
                                    onChanged: (_) => setState(() {}),
                                    validator: (value) {
                                      if (value == null ||
                                          value.trim().isEmpty) {
                                        return l10n.bookFormErrAuthorRequired;
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 14),

                                  // Category chip picker
                                  Text(
                                    l10n.bookFormCategoryLabel,
                                    style: theme.textTheme.labelMedium?.copyWith(
                                      color: palette.espressoBrown,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      for (final category in categories)
                                        _CategoryOptionChip(
                                          key: ValueKey(
                                            'book-form-cat-${category.id}',
                                          ),
                                          category: category,
                                          label: category.localizedName(locale),
                                          selected:
                                              _selectedCategoryId ==
                                              category.id,
                                          onTap: formState.isSubmitting
                                              ? null
                                              : () {
                                                  setState(() {
                                                    _selectedCategoryId =
                                                        category.id;
                                                    _categoryError = null;
                                                  });
                                                },
                                        ),
                                    ],
                                  ),
                                  if (_categoryError != null) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      _categoryError!,
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: palette.error,
                                      ),
                                    ),
                                  ],

                                  const SizedBox(height: 14),
                                  // Quantity + Price row
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            KitabiTextField(
                                              key: const ValueKey(
                                                'book-form-qty-field',
                                              ),
                                              controller: _quantityController,
                                              labelText:
                                                  l10n.bookFormQuantityLabel,
                                              prefixIcon:
                                                  PhosphorIconsRegular.package,
                                              enabled: !formState.isSubmitting,
                                              keyboardType:
                                                  TextInputType.number,
                                              inputFormatters: [
                                                FilteringTextInputFormatter
                                                    .digitsOnly,
                                              ],
                                              onChanged: (_) => setState(() {}),
                                              validator: (value) {
                                                final parsed = int.tryParse(
                                                  value?.trim() ?? '',
                                                );
                                                if (parsed == null ||
                                                    parsed < 0) {
                                                  return l10n
                                                      .bookFormErrQuantityInvalid;
                                                }
                                                return null;
                                              },
                                            ),
                                            const SizedBox(height: 6),
                                            Row(
                                              children: [
                                                _MiniQtyBtn(
                                                  icon: PhosphorIconsRegular
                                                      .minus,
                                                  onTap: formState.isSubmitting
                                                      ? null
                                                      : () => _stepQuantity(-1),
                                                ),
                                                const SizedBox(width: 8),
                                                _MiniQtyBtn(
                                                  icon:
                                                      PhosphorIconsRegular.plus,
                                                  onTap: formState.isSubmitting
                                                      ? null
                                                      : () => _stepQuantity(1),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: KitabiTextField(
                                          key: const ValueKey(
                                            'book-form-price-field',
                                          ),
                                          controller: _priceController,
                                          labelText: l10n.bookFormPriceLabel,
                                          prefixIcon: PhosphorIconsRegular
                                              .currencyDollar,
                                          enabled: !formState.isSubmitting,
                                          keyboardType: const TextInputType
                                              .numberWithOptions(
                                            decimal: true,
                                          ),
                                          textInputAction: TextInputAction.next,
                                          onChanged: (_) => setState(() {}),
                                          validator: (value) {
                                            final parsed = double.tryParse(
                                              value?.trim() ?? '',
                                            );
                                            if (parsed == null || parsed < 0) {
                                              return l10n
                                                  .bookFormErrPriceInvalid;
                                            }
                                            return null;
                                          },
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  KitabiTextField(
                                    key: const ValueKey(
                                      'book-form-cover-field',
                                    ),
                                    controller: _coverUrlController,
                                    labelText: l10n.bookFormCoverUrlLabel,
                                    hintText: l10n.bookFormCoverUrlHint,
                                    errorText:
                                        formState.fieldError('cover_url'),
                                    prefixIcon: PhosphorIconsRegular.link,
                                    enabled: !formState.isSubmitting,
                                    keyboardType: TextInputType.url,
                                    textDirection: TextDirection.ltr,
                                    textInputAction: TextInputAction.next,
                                    onChanged: (_) => setState(() {}),
                                    validator: (value) {
                                      final trimmed = value?.trim() ?? '';
                                      if (trimmed.isEmpty) return null;
                                      final isRelativeStorage =
                                          !trimmed.contains(RegExp(r'\s')) &&
                                          (trimmed.startsWith('/storage/') ||
                                              trimmed.startsWith('storage/') ||
                                              trimmed.startsWith('/books/') ||
                                              trimmed.startsWith('books/'));
                                      if (isRelativeStorage) return null;
                                      final uri = Uri.tryParse(trimmed);
                                      final valid =
                                          uri != null &&
                                          uri.hasScheme &&
                                          (uri.scheme == 'http' ||
                                              uri.scheme == 'https') &&
                                          uri.host.isNotEmpty;
                                      if (!valid) {
                                        return l10n.bookFormErrCoverUrlInvalid;
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 12),
                                  KitabiTextField(
                                    key: const ValueKey(
                                      'book-form-description-field',
                                    ),
                                    controller: _descriptionController,
                                    labelText: l10n.bookFormDescriptionLabel,
                                    hintText: l10n.bookFormDescriptionHint,
                                    errorText:
                                        formState.fieldError('description'),
                                    prefixIcon: PhosphorIconsRegular.notePencil,
                                    maxLines: 4,
                                    enabled: !formState.isSubmitting,
                                    validator: (value) {
                                      if (value == null ||
                                          value.trim().isEmpty) {
                                        return l10n
                                            .bookFormErrDescriptionRequired;
                                      }
                                      return null;
                                    },
                                  ),
                                  if (formState.errorMessage != null) ...[
                                    const SizedBox(height: 12),
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: palette.errorSoft,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            PhosphorIconsRegular.warningCircle,
                                            size: 18,
                                            color: palette.error,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              formState.errorMessage!,
                                              style: theme.textTheme.bodySmall
                                                  ?.copyWith(
                                                color: palette.error,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
            bottomNavigationBar: _isHydratingBook
                ? null
                : Container(
                    decoration: BoxDecoration(
                      color: palette.warmIvory,
                      border: Border(
                        top: BorderSide(color: palette.parchmentBorder),
                      ),
                    ),
                    child: SafeArea(
                      top: false,
                      minimum: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                      child: KitabiAnimatedButton(
                        key: const ValueKey('book-form-submit-btn'),
                        label: widget.isEditMode
                            ? l10n.bookFormSubmitEdit
                            : l10n.bookFormSubmitAdd,
                        leadingIcon: widget.isEditMode
                            ? PhosphorIconsRegular.checkCircle
                            : PhosphorIconsRegular.plusCircle,
                        expanded: true,
                        isLoading: formState.isSubmitting,
                        onPressed: formState.isSubmitting
                            ? null
                            : () => _submitForm(formContext),
                      ),
                    ),
                  ),
          );
        },
      ),
    );
  }
}

class _CategoryOptionChip extends StatelessWidget {
  const _CategoryOptionChip({
    super.key,
    required this.category,
    required this.label,
    required this.selected,
    this.onTap,
  });

  final CategoryModel category;
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? palette.espressoBrown : palette.softBeige,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? palette.espressoBrown : palette.parchmentBorder,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                category.iconData,
                size: 14,
                color: selected ? palette.honeyGoldLight : palette.espressoBrown,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: selected ? palette.warmIvory : palette.deepInk,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniQtyBtn extends StatelessWidget {
  const _MiniQtyBtn({
    required this.icon,
    this.onTap,
  });

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    return Material(
      color: palette.softBeige,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: 34,
          height: 30,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: palette.parchmentBorder),
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 15, color: palette.espressoBrown),
        ),
      ),
    );
  }
}
