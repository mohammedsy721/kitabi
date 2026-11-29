import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/kitabi_widgets.dart';
import '../../data/models/book_model.dart';
import '../../data/models/category_model.dart';
import 'book_card.dart';

/// Live warm-paper preview of a book card rendered while the Library Owner
/// fills in or edits book details, cover URL, pricing, and stock quantity.
class LiveBookPreviewCard extends StatelessWidget {
  const LiveBookPreviewCard({
    super.key,
    required this.title,
    required this.author,
    required this.category,
    required this.availableQuantity,
    required this.price,
    this.coverUrl,
  });

  final String title;
  final String author;
  final CategoryModel? category;
  final int availableQuantity;
  final double price;
  final String? coverUrl;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context);

    final displayTitle = title.trim().isEmpty
        ? l10n.bookFormTitleHint
        : title.trim();
    final displayAuthor = author.trim().isEmpty
        ? l10n.bookFormAuthorHint
        : author.trim();
    final normalizedCover = AppConfig.resolveMediaUrl(coverUrl);
    final previewBook = BookModel(
      id: 0,
      title: displayTitle,
      author: displayAuthor,
      categoryId: category?.id ?? 0,
      categoryNameAr: category?.nameAr ?? '',
      categoryNameEn: category?.nameEn ?? '',
      availableQuantity: availableQuantity,
      price: price,
      description: '',
      coverUrl: normalizedCover,
    );

    final isAvailable = availableQuantity > 0;
    final statusColor = isAvailable ? palette.success : palette.error;
    final statusBg = isAvailable ? palette.successSoft : palette.errorSoft;

    return KitabiCard(
      animateEntrance: false,
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 82,
            height: 118,
            child: BookCoverView(
              book: previewBook,
              compact: true,
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (category != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: palette.softBeige,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: palette.parchmentBorder),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          category!.iconData,
                          size: 13,
                          color: palette.espressoBrown,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            category!.localizedName(locale),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: palette.espressoDark,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 8),
                Text(
                  displayTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: title.trim().isEmpty
                        ? palette.mutedSepia
                        : palette.deepInk,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  displayAuthor,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: palette.mutedSepia,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: statusBg,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isAvailable
                                ? PhosphorIconsRegular.package
                                : PhosphorIconsRegular.prohibit,
                            size: 13,
                            color: statusColor,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            isAvailable
                                ? l10n.catalogAvailableCount(availableQuantity)
                                : l10n.catalogOutOfStock,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: statusColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      l10n.formatPrice(price),
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: palette.espressoBrown,
                        fontWeight: FontWeight.w800,
                      ),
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
