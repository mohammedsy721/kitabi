import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/config/app_config.dart';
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
import '../widgets/book_card.dart';

/// Library Owner screen for adding a new book or editing an existing book with
/// a calm editorial layout, typed custom category + icon picker, Syrian Pound
/// (ل.س) pricing, stock stepper, and optional device file cover image upload.
class AddEditBookScreen extends StatefulWidget {
  const AddEditBookScreen({
    super.key,
    this.bookId,
    this.initialBook,
    this.coverImagePicker,
  });

  final int? bookId;
  final BookModel? initialBook;

  /// Optional custom image picker callback (defaults to picking from device
  /// gallery/files via `image_picker`). Exposed for clean widget testing.
  final Future<String?> Function()? coverImagePicker;

  bool get isEditMode => bookId != null || initialBook != null;

  @override
  State<AddEditBookScreen> createState() => _AddEditBookScreenState();
}

class _AddEditBookScreenState extends State<AddEditBookScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleController;
  late final TextEditingController _authorController;
  late final TextEditingController _categoryController;
  late final TextEditingController _quantityController;
  late final TextEditingController _priceController;
  late final TextEditingController _descriptionController;

  int? _selectedCategoryId;
  String _selectedIconKey = 'book_open';
  String? _pickedCoverPath;
  bool _isPickingCover = false;
  bool _isHydratingBook = false;
  bool _didInitLocaleFields = false;
  BookModel? _resolvedBook;

  @override
  void initState() {
    super.initState();
    _resolvedBook = widget.initialBook;
    _titleController = TextEditingController(text: _resolvedBook?.title ?? '');
    _authorController = TextEditingController(
      text: _resolvedBook?.author ?? '',
    );
    _categoryController = TextEditingController();
    _quantityController = TextEditingController(
      text: _resolvedBook != null ? '${_resolvedBook!.availableQuantity}' : '1',
    );
    _priceController = TextEditingController(
      text: _resolvedBook != null
          ? _formatEditablePrice(_resolvedBook!.price)
          : '0',
    );
    _descriptionController = TextEditingController(
      text: _resolvedBook?.description ?? '',
    );
    _selectedCategoryId = _resolvedBook?.categoryId;
    final initialCover = _resolvedBook?.coverUrl?.trim();
    _pickedCoverPath =
        (initialCover == null || initialCover.isEmpty) ? null : initialCover;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _bootstrapData();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didInitLocaleFields && _resolvedBook != null) {
      _didInitLocaleFields = true;
      final locale = Localizations.localeOf(context);
      final categories = _extractCategories(context.read<BooksCubit>().state);
      _syncCategoryFieldsFromBook(_resolvedBook!, categories, locale);
    }
  }

  Future<void> _bootstrapData() async {
    final booksCubit = context.read<BooksCubit>();
    if (booksCubit.state is BooksInitial) {
      await booksCubit.loadCatalog();
      if (!mounted) return;
    }

    final categories = _extractCategories(booksCubit.state);
    final locale = Localizations.localeOf(context);

    if (widget.isEditMode && _resolvedBook == null && widget.bookId != null) {
      final cached = booksCubit.findCachedBookById(widget.bookId!);
      if (cached != null) {
        _populateFromBook(cached, categories, locale);
      } else {
        setState(() => _isHydratingBook = true);
        final fetched = await booksCubit.getBookById(widget.bookId!);
        if (!mounted) return;
        setState(() => _isHydratingBook = false);
        if (fetched != null) {
          _populateFromBook(fetched, categories, locale);
        }
      }
    } else if (_resolvedBook != null) {
      setState(() {
        _syncCategoryFieldsFromBook(_resolvedBook!, categories, locale);
      });
    }
  }

  void _syncCategoryFieldsFromBook(
    BookModel book,
    List<CategoryModel> categories,
    Locale locale,
  ) {
    _selectedCategoryId = book.categoryId;
    CategoryModel? matched;
    for (final category in categories) {
      if (category.id == book.categoryId) {
        matched = category;
        break;
      }
    }
    if (matched != null) {
      _selectedIconKey = matched.iconKey;
      if (_categoryController.text.trim().isEmpty) {
        _categoryController.text = matched.localizedName(locale);
      }
    } else if (_categoryController.text.trim().isEmpty) {
      _categoryController.text = book.localizedCategoryName(locale);
    }
  }

  void _populateFromBook(
    BookModel book,
    List<CategoryModel> categories,
    Locale locale,
  ) {
    final trimmedCover = book.coverUrl?.trim();
    setState(() {
      _resolvedBook = book;
      _titleController.text = book.title;
      _authorController.text = book.author;
      _quantityController.text = '${book.availableQuantity}';
      _priceController.text = _formatEditablePrice(book.price);
      _descriptionController.text = book.description;
      _pickedCoverPath =
          (trimmedCover == null || trimmedCover.isEmpty) ? null : trimmedCover;
      _categoryController.clear();
      _syncCategoryFieldsFromBook(book, categories, locale);
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _authorController.dispose();
    _categoryController.dispose();
    _quantityController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  String _formatEditablePrice(double value) {
    if (value == value.roundToDouble()) {
      return value.round().toString();
    }
    final formatted = value.toStringAsFixed(2);
    if (formatted.endsWith('0')) {
      return formatted.substring(0, formatted.length - 1);
    }
    return formatted;
  }

  String _normalizeDigits(String raw) {
    const arabicIndic = '٠١٢٣٤٥٦٧٨٩';
    const easternArabic = '۰۱۲۳۴۵۶۷۸۹';
    final buffer = StringBuffer();
    for (final rune in raw.trim().runes) {
      final ch = String.fromCharCode(rune);
      final arIdx = arabicIndic.indexOf(ch);
      if (arIdx != -1) {
        buffer.write(arIdx);
        continue;
      }
      final faIdx = easternArabic.indexOf(ch);
      if (faIdx != -1) {
        buffer.write(faIdx);
        continue;
      }
      if (ch == '٫') {
        buffer.write('.');
        continue;
      }
      buffer.write(ch);
    }
    return buffer.toString();
  }

  List<CategoryModel> _extractCategories(BooksState state) {
    return switch (state) {
      BooksLoaded(:final categories) => categories,
      BooksLoading(:final categories) => categories,
      BooksError(:final categories) => categories,
      BooksInitial() => const <CategoryModel>[],
    };
  }

  CategoryModel? _findCategoryByName(
    List<CategoryModel> categories,
    String rawName,
  ) {
    final normalized = rawName.trim().toLowerCase();
    if (normalized.isEmpty) return null;
    for (final category in categories) {
      if (category.nameAr.trim().toLowerCase() == normalized ||
          category.nameEn.trim().toLowerCase() == normalized) {
        return category;
      }
    }
    return null;
  }

  void _stepQuantity(int delta) {
    final current =
        int.tryParse(_normalizeDigits(_quantityController.text)) ?? 0;
    final next = (current + delta).clamp(0, 9999);
    setState(() {
      _quantityController.text = '$next';
    });
  }

  Future<String?> _defaultPickCoverImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 88,
      maxWidth: 1600,
    );
    return picked?.path;
  }

  Future<void> _pickCoverImage(BuildContext formContext) async {
    if (_isPickingCover) return;
    setState(() => _isPickingCover = true);

    try {
      final pickerFn = widget.coverImagePicker ?? _defaultPickCoverImage;
      final selectedPath = await pickerFn();
      if (!mounted) return;
      final trimmed = selectedPath?.trim();
      if (trimmed != null && trimmed.isNotEmpty) {
        setState(() => _pickedCoverPath = trimmed);
      }
    } catch (_) {
      if (!mounted) return;
      final palette = context.kitabiColors;
      final l10n = context.l10n;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: palette.error,
            content: Text(
              l10n.bookFormCoverPickError,
              style: TextStyle(
                color: palette.warmIvory,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        );
    } finally {
      if (mounted) {
        setState(() => _isPickingCover = false);
      }
    }
  }

  void _removeCoverImage() {
    setState(() => _pickedCoverPath = null);
  }

  Future<void> _submitForm(
    BuildContext formContext,
    List<CategoryModel> categories,
  ) async {
    FocusScope.of(formContext).unfocus();
    final l10n = formContext.l10n;

    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) {
      final priceVal = double.tryParse(_normalizeDigits(_priceController.text));
      if (priceVal == null || priceVal <= 0) {
        final palette = formContext.kitabiColors;
        ScaffoldMessenger.of(formContext)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              backgroundColor: palette.error,
              content: Row(
                children: [
                  Icon(
                    PhosphorIconsRegular.warningCircle,
                    size: 18,
                    color: palette.warmIvory,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.bookFormErrPriceInvalid,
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
      return;
    }

    final typedCategory = _categoryController.text.trim();
    final matchedCategory = _findCategoryByName(categories, typedCategory);
    final resolvedCategoryId = matchedCategory?.id ?? _selectedCategoryId ?? 0;

    final parsedQuantity = int.parse(
      _normalizeDigits(_quantityController.text),
    );
    final parsedPrice = double.parse(_normalizeDigits(_priceController.text));

    final payload = BookFormPayload(
      title: _titleController.text.trim(),
      author: _authorController.text.trim(),
      categoryId: resolvedCategoryId,
      categoryName: typedCategory,
      categoryIconKey: _selectedIconKey,
      availableQuantity: parsedQuantity,
      price: parsedPrice,
      description: _descriptionController.text.trim(),
      coverUrl: _pickedCoverPath,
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
          final formState = formContext.watch<BookFormCubit>().state;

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
                        KitabiShimmer.box(height: 240),
                        const SizedBox(height: 16),
                        KitabiShimmer.box(height: 220),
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
                                height: 1.45,
                              ),
                            ),
                            const SizedBox(height: 16),

                            // ── Card 1: Book Details ──
                            KitabiCard(
                              animateEntrance: false,
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _SectionCardHeader(
                                    icon: PhosphorIconsRegular.bookOpen,
                                    title: l10n.bookFormDetailsHeading,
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
                                    maxLines: 3,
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
                                ],
                              ),
                            ),

                            const SizedBox(height: 14),

                            // ── Card 2: Typed Category & Icon Picker ──
                            KitabiCard(
                              animateEntrance: false,
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _SectionCardHeader(
                                    icon: PhosphorIconsRegular.tag,
                                    title: l10n.bookFormSectionCategory,
                                  ),
                                  const SizedBox(height: 14),
                                  KitabiTextField(
                                    key: const ValueKey(
                                      'book-form-category-field',
                                    ),
                                    controller: _categoryController,
                                    labelText: l10n.bookFormCategoryLabel,
                                    hintText: l10n.bookFormCategoryHint,
                                    errorText:
                                        formState.fieldError('category_id') ??
                                        formState.fieldError('category_name'),
                                    prefixIcon: CategoryModel.iconForKey(
                                      _selectedIconKey,
                                    ),
                                    enabled: !formState.isSubmitting,
                                    textInputAction: TextInputAction.next,
                                    onChanged: (value) {
                                      final matched = _findCategoryByName(
                                        categories,
                                        value,
                                      );
                                      setState(() {
                                        _selectedCategoryId = matched?.id;
                                      });
                                    },
                                    validator: (value) {
                                      if (value == null ||
                                          value.trim().isEmpty) {
                                        return l10n.bookFormErrCategoryRequired;
                                      }
                                      return null;
                                    },
                                  ),
                                  if (categories.isNotEmpty) ...[
                                    const SizedBox(height: 12),
                                    Text(
                                      l10n.bookFormCategoryExistingHint,
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: palette.mutedSepia,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 7,
                                      runSpacing: 7,
                                      children: [
                                        for (final category in categories)
                                          _CategoryOptionChip(
                                            key: ValueKey(
                                              'book-form-cat-${category.id}',
                                            ),
                                            category: category,
                                            label:
                                                category.localizedName(locale),
                                            selected: _isCategoryChipSelected(
                                              category,
                                            ),
                                            onTap: formState.isSubmitting
                                                ? null
                                                : () {
                                                    setState(() {
                                                      _selectedCategoryId =
                                                          category.id;
                                                      _selectedIconKey =
                                                          category.iconKey;
                                                      _categoryController.text =
                                                          category
                                                              .localizedName(
                                                                locale,
                                                              );
                                                    });
                                                  },
                                          ),
                                      ],
                                    ),
                                  ],
                                  const SizedBox(height: 16),
                                  Divider(
                                    height: 1,
                                    color: palette.parchmentBorder.withValues(
                                      alpha: 0.75,
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  Text(
                                    l10n.bookFormCategoryIconLabel,
                                    style: theme.textTheme.labelLarge?.copyWith(
                                      color: palette.deepInk,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  GridView.builder(
                                    shrinkWrap: true,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    itemCount:
                                        CategoryModel.availableIconOptions.length,
                                    gridDelegate:
                                        const SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 4,
                                      mainAxisSpacing: 8,
                                      crossAxisSpacing: 8,
                                      childAspectRatio: 1.42,
                                    ),
                                    itemBuilder: (context, index) {
                                      final option = CategoryModel
                                          .availableIconOptions[index];
                                      final isSelected =
                                          _selectedIconKey == option.key;
                                      return _CategoryIconTile(
                                        key: ValueKey(
                                          'book-form-icon-${option.key}',
                                        ),
                                        option: option,
                                        selected: isSelected,
                                        onTap: formState.isSubmitting
                                            ? null
                                            : () {
                                                setState(() {
                                                  _selectedIconKey = option.key;
                                                });
                                              },
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 14),

                            // ── Card 3: Stock & Pricing (SYP ل.س) ──
                            KitabiCard(
                              animateEntrance: false,
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _SectionCardHeader(
                                    icon: PhosphorIconsRegular.coins,
                                    title: l10n.bookFormSectionInventory,
                                  ),
                                  const SizedBox(height: 14),
                                  KitabiTextField(
                                    key: const ValueKey(
                                      'book-form-price-field',
                                    ),
                                    controller: _priceController,
                                    labelText: l10n.bookFormPriceLabel,
                                    hintText: l10n.bookFormPriceHint,
                                    errorText: formState.fieldError('price'),
                                    prefixIcon: PhosphorIconsRegular.coins,
                                    suffixIcon: Padding(
                                      padding: const EdgeInsetsDirectional.only(
                                        end: 10,
                                        start: 6,
                                      ),
                                      child: UnconstrainedBox(
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: palette.softBeige,
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            border: Border.all(
                                              color: palette.parchmentBorder,
                                            ),
                                          ),
                                          child: Text(
                                            l10n.currencySymbol,
                                            style: theme.textTheme.labelMedium
                                                ?.copyWith(
                                              color: palette.espressoBrown,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    enabled: !formState.isSubmitting,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                    inputFormatters: [
                                      FilteringTextInputFormatter.allow(
                                        RegExp(r'[0-9٠-٩۰-۹.٫]'),
                                      ),
                                    ],
                                    textInputAction: TextInputAction.next,
                                    onChanged: (_) => setState(() {}),
                                    validator: (value) {
                                      final parsed = double.tryParse(
                                        _normalizeDigits(value ?? ''),
                                      );
                                      if (parsed == null || parsed <= 0) {
                                        return l10n.bookFormErrPriceInvalid;
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: KitabiTextField(
                                          key: const ValueKey(
                                            'book-form-qty-field',
                                          ),
                                          controller: _quantityController,
                                          labelText: l10n.bookFormQuantityLabel,
                                          errorText: formState.fieldError(
                                            'available_quantity',
                                          ),
                                          prefixIcon:
                                              PhosphorIconsRegular.package,
                                          enabled: !formState.isSubmitting,
                                          keyboardType: TextInputType.number,
                                          inputFormatters: [
                                            FilteringTextInputFormatter.allow(
                                              RegExp(r'[0-9٠-٩۰-۹]'),
                                            ),
                                          ],
                                          onChanged: (_) => setState(() {}),
                                          validator: (value) {
                                            final parsed = int.tryParse(
                                              _normalizeDigits(value ?? ''),
                                            );
                                            if (parsed == null || parsed < 0) {
                                              return l10n
                                                  .bookFormErrQuantityInvalid;
                                            }
                                            return null;
                                          },
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: Row(
                                          children: [
                                            _StepperSquareBtn(
                                              icon: PhosphorIconsRegular.minus,
                                              onTap: formState.isSubmitting
                                                  ? null
                                                  : () => _stepQuantity(-1),
                                            ),
                                            const SizedBox(width: 8),
                                            _StepperSquareBtn(
                                              icon: PhosphorIconsRegular.plus,
                                              onTap: formState.isSubmitting
                                                  ? null
                                                  : () => _stepQuantity(1),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 14),

                            // ── Card 4: Optional Cover Image File Upload ──
                            KitabiCard(
                              animateEntrance: false,
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _SectionCardHeader(
                                    icon: PhosphorIconsRegular.image,
                                    title: l10n.bookFormCoverSectionLabel,
                                  ),
                                  const SizedBox(height: 12),
                                  _CoverUploadSection(
                                    coverPath: _pickedCoverPath,
                                    bookTitle: _titleController.text,
                                    bookAuthor: _authorController.text,
                                    isBusy:
                                        _isPickingCover ||
                                        formState.isSubmitting,
                                    onPickCover: () =>
                                        _pickCoverImage(formContext),
                                    onRemoveCover: _removeCoverImage,
                                  ),
                                ],
                              ),
                            ),

                            if (formState.errorMessage != null) ...[
                              const SizedBox(height: 14),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: palette.errorSoft,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: palette.error.withValues(alpha: 0.3),
                                  ),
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
                      boxShadow: [
                        BoxShadow(
                          color: palette.deepInk.withValues(alpha: 0.05),
                          blurRadius: 12,
                          offset: const Offset(0, -3),
                        ),
                      ],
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
                        enableShimmer: false,
                        isLoading: formState.isSubmitting,
                        onPressed: formState.isSubmitting
                            ? null
                            : () => _submitForm(formContext, categories),
                      ),
                    ),
                  ),
          );
        },
      ),
    );
  }

  bool _isCategoryChipSelected(CategoryModel category) {
    if (_selectedCategoryId == category.id) return true;
    final typed = _categoryController.text.trim().toLowerCase();
    if (typed.isEmpty) return false;
    return category.nameAr.trim().toLowerCase() == typed ||
        category.nameEn.trim().toLowerCase() == typed;
  }
}

class _SectionCardHeader extends StatelessWidget {
  const _SectionCardHeader({
    required this.icon,
    required this.title,
  });

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);

    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: palette.softBeige,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: palette.parchmentBorder),
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 17, color: palette.espressoBrown),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              color: palette.deepInk,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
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

class _CategoryIconTile extends StatelessWidget {
  const _CategoryIconTile({
    super.key,
    required this.option,
    required this.selected,
    this.onTap,
  });

  final CategoryIconOption option;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 190),
          curve: Curves.easeOutCubic,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected
                ? palette.espressoBrown
                : palette.softBeige.withValues(alpha: 0.65),
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: selected ? palette.espressoBrown : palette.parchmentBorder,
              width: selected ? 1.4 : 1.0,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: palette.espressoBrown.withValues(alpha: 0.16),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Icon(
            option.icon,
            size: 22,
            color: selected ? palette.honeyGoldLight : palette.espressoBrown,
          ),
        ),
      ),
    );
  }
}

class _StepperSquareBtn extends StatelessWidget {
  const _StepperSquareBtn({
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
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 44,
          height: 46,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: palette.parchmentBorder),
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 18, color: palette.espressoBrown),
        ),
      ),
    );
  }
}

class _CoverUploadSection extends StatelessWidget {
  const _CoverUploadSection({
    required this.coverPath,
    required this.bookTitle,
    required this.bookAuthor,
    required this.isBusy,
    required this.onPickCover,
    required this.onRemoveCover,
  });

  final String? coverPath;
  final String bookTitle;
  final String bookAuthor;
  final bool isBusy;
  final VoidCallback onPickCover;
  final VoidCallback onRemoveCover;

  String _extractFileName(String path) {
    final normalized = path.replaceAll('\\', '/');
    final segments = normalized.split('/').where((s) => s.isNotEmpty).toList();
    return segments.isEmpty ? path : segments.last;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final hasCover = coverPath != null && coverPath!.trim().isNotEmpty;

    if (!hasCover) {
      return Material(
        color: Colors.transparent,
        child: InkWell(
          key: const ValueKey('book-form-pick-cover-btn'),
          onTap: isBusy ? null : onPickCover,
          borderRadius: BorderRadius.circular(16),
          child: CustomPaint(
            painter: _DashedBorderPainter(
              color: palette.espressoLight.withValues(alpha: 0.35),
              radius: 16,
            ),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
              decoration: BoxDecoration(
                color: palette.softBeige.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: palette.warmIvory,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: palette.honeyGold.withValues(alpha: 0.6),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      PhosphorIconsRegular.uploadSimple,
                      size: 21,
                      color: palette.espressoBrown,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    l10n.bookFormCoverUploadTitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: palette.deepInk,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.bookFormCoverUploadSubtitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: palette.mutedSepia,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final previewBook = BookModel(
      id: 0,
      title: bookTitle.trim().isEmpty ? l10n.bookFormTitleHint : bookTitle.trim(),
      author:
          bookAuthor.trim().isEmpty ? l10n.bookFormAuthorHint : bookAuthor.trim(),
      categoryId: 0,
      categoryNameAr: '',
      categoryNameEn: '',
      availableQuantity: 1,
      price: 0,
      description: '',
      coverUrl: AppConfig.resolveMediaUrl(coverPath),
    );

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.softBeige.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.parchmentBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 66,
            height: 94,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              boxShadow: [
                BoxShadow(
                  color: palette.deepInk.withValues(alpha: 0.12),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: BookCoverView(
              book: previewBook,
              compact: true,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: palette.successSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        PhosphorIconsRegular.checkCircle,
                        size: 13,
                        color: palette.success,
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          l10n.bookFormCoverSelectedBadge,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: palette.success,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _extractFileName(coverPath!),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textDirection: TextDirection.ltr,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: palette.mutedSepia,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _CoverActionPill(
                      key: const ValueKey('book-form-pick-cover-btn'),
                      icon: PhosphorIconsRegular.arrowsClockwise,
                      label: l10n.bookFormCoverChangeBtn,
                      background: palette.warmIvory,
                      foreground: palette.espressoBrown,
                      borderColor: palette.parchmentBorder,
                      onTap: isBusy ? null : onPickCover,
                    ),
                    _CoverActionPill(
                      key: const ValueKey('book-form-remove-cover-btn'),
                      icon: PhosphorIconsRegular.trash,
                      label: l10n.bookFormCoverRemoveBtn,
                      background: palette.errorSoft,
                      foreground: palette.error,
                      borderColor: palette.error.withValues(alpha: 0.25),
                      onTap: isBusy ? null : onRemoveCover,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CoverActionPill extends StatelessWidget {
  const _CoverActionPill({
    super.key,
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
    required this.borderColor,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;
  final Color borderColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: foreground),
              const SizedBox(width: 5),
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: foreground,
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

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({
    required this.color,
    required this.radius,
  });

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);

    const dashWidth = 6.0;
    const dashGap = 5.0;

    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = (distance + dashWidth).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashWidth + dashGap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}
