import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/kitabi_widgets.dart';
import '../../data/models/book_model.dart';
import '../../data/repositories/books_repository.dart';
import '../cubit/book_form_cubit.dart';
import '../cubit/book_form_state.dart';
import '../cubit/books_cubit.dart';
import 'book_card.dart';

/// Tactile warm-paper modal bottom sheet letting the Library Owner quickly
/// increment, decrement, or type exact copy counts for a book.
class QuickStockSheet extends StatefulWidget {
  const QuickStockSheet({
    super.key,
    required this.book,
  });

  final BookModel book;

  /// Opens [QuickStockSheet] and returns the updated [BookModel] when saved.
  static Future<BookModel?> show(
    BuildContext context, {
    required BookModel book,
  }) {
    final booksRepository = context.read<BooksRepository>();
    final booksCubit = context.read<BooksCubit>();

    return showModalBottomSheet<BookModel>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BlocProvider<BookFormCubit>(
        create: (_) => BookFormCubit(
          booksRepository: booksRepository,
          onCatalogChanged: () => booksCubit.refreshCatalog(),
        ),
        child: QuickStockSheet(book: book),
      ),
    );
  }

  @override
  State<QuickStockSheet> createState() => _QuickStockSheetState();
}

class _QuickStockSheetState extends State<QuickStockSheet> {
  late int _quantity;
  late final TextEditingController _qtyController;

  @override
  void initState() {
    super.initState();
    _quantity = widget.book.availableQuantity;
    _qtyController = TextEditingController(text: '$_quantity');
  }

  @override
  void dispose() {
    _qtyController.dispose();
    super.dispose();
  }

  void _setQuantity(int next) {
    final safe = next.clamp(0, 9999);
    setState(() {
      _quantity = safe;
      _qtyController.value = TextEditingValue(
        text: '$safe',
        selection: TextSelection.collapsed(offset: '$safe'.length),
      );
    });
  }

  Future<void> _saveStock() async {
    FocusScope.of(context).unfocus();
    final updated = await context.read<BookFormCubit>().adjustStock(
      widget.book.id,
      _quantity,
    );
    if (!mounted || updated == null) return;

    final palette = context.kitabiColors;
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop(updated);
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
                  l10n.quickStockUpdatedToast(updated.availableQuantity),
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
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return BlocBuilder<BookFormCubit, BookFormState>(
      builder: (context, formState) {
        final isLoading = formState.isSubmitting;
        final isAvailable = _quantity > 0;

        return AnimatedPadding(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: EdgeInsets.only(bottom: bottomInset),
          child: Container(
            decoration: BoxDecoration(
              color: palette.warmIvory,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
              border: Border.all(color: palette.parchmentBorder),
            ),
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: palette.parchmentBorder,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    SizedBox(
                      width: 48,
                      height: 68,
                      child: BookCoverView(
                        book: widget.book,
                        compact: true,
                        borderRadius: BorderRadius.circular(9),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.quickStockTitle,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: palette.deepInk,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            widget.book.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: palette.espressoBrown,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l10n.quickStockSubtitle,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: palette.mutedSepia,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Stepper + direct integer input
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: palette.softBeige.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: palette.parchmentBorder),
                  ),
                  child: Row(
                    children: [
                      _StockStepButton(
                        key: const ValueKey('quick-stock-dec'),
                        icon: PhosphorIconsRegular.minus,
                        onTap: isLoading ? null : () => _setQuantity(_quantity - 1),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          key: const ValueKey('quick-stock-input'),
                          controller: _qtyController,
                          enabled: !isLoading,
                          textAlign: TextAlign.center,
                          keyboardType: TextInputType.number,
                          inputFormatters: <TextInputFormatter>[
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          style: theme.textTheme.headlineMedium?.copyWith(
                            color: palette.deepInk,
                            fontWeight: FontWeight.w800,
                          ),
                          decoration: const InputDecoration(
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            filled: false,
                            contentPadding: EdgeInsets.zero,
                          ),
                          onChanged: (value) {
                            final parsed = int.tryParse(value) ?? 0;
                            setState(() => _quantity = parsed.clamp(0, 9999));
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      _StockStepButton(
                        key: const ValueKey('quick-stock-inc'),
                        icon: PhosphorIconsRegular.plus,
                        onTap: isLoading ? null : () => _setQuantity(_quantity + 1),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),
                // Quick preset chips & live availability badge
                Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          _PresetChip(
                            label: '0',
                            onTap: isLoading ? null : () => _setQuantity(0),
                          ),
                          _PresetChip(
                            label: '+1',
                            onTap: isLoading
                                ? null
                                : () => _setQuantity(_quantity + 1),
                          ),
                          _PresetChip(
                            label: '+5',
                            onTap: isLoading
                                ? null
                                : () => _setQuantity(_quantity + 5),
                          ),
                          _PresetChip(
                            label: '+10',
                            onTap: isLoading
                                ? null
                                : () => _setQuantity(_quantity + 10),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: isAvailable
                            ? palette.successSoft
                            : palette.errorSoft,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        isAvailable
                            ? l10n.catalogAvailableCount(_quantity)
                            : l10n.catalogOutOfStock,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: isAvailable ? palette.success : palette.error,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),

                if (formState.errorMessage != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    formState.errorMessage!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: palette.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],

                const SizedBox(height: 18),
                KitabiAnimatedButton(
                  key: const ValueKey('quick-stock-save-btn'),
                  label: l10n.quickStockSaveBtn,
                  leadingIcon: PhosphorIconsRegular.checkCircle,
                  expanded: true,
                  isLoading: isLoading,
                  onPressed: isLoading ? null : _saveStock,
                ),
              ],
            ),
            ),
          ),
        );
      },
    );
  }
}

class _StockStepButton extends StatelessWidget {
  const _StockStepButton({
    super.key,
    required this.icon,
    this.onTap,
  });

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    return Material(
      color: palette.warmIvory,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 44,
          height: 44,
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

class _PresetChip extends StatelessWidget {
  const _PresetChip({required this.label, this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    return Material(
      color: palette.parchmentCream,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: palette.parchmentBorder),
          ),
          child: Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: palette.espressoBrown,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
