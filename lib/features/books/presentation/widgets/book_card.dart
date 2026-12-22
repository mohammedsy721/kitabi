import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/kitabi_widgets.dart';
import '../../data/models/book_model.dart';

/// Reusable book cover renderer supporting network images with warm-paper
/// shimmer loading and an embossed classic hardcover fallback.
class BookCoverView extends StatelessWidget {
  const BookCoverView({
    super.key,
    required this.book,
    this.borderRadius = BorderRadius.zero,
    this.compact = false,
  });

  final BookModel book;
  final BorderRadius borderRadius;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final trimmedUrl = book.resolvedCoverUrl;
    final hasCover = trimmedUrl != null && trimmedUrl.isNotEmpty;
    final isLocalFile = !kIsWeb && AppConfig.isLocalFilePath(trimmedUrl);

    Widget buildImage() {
      if (!hasCover) {
        return _ClassicCoverFallback(book: book, compact: compact);
      }
      if (isLocalFile) {
        final localPath = AppConfig.toLocalFilePath(trimmedUrl);
        return Image.file(
          File(localPath),
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          errorBuilder: (context, error, stackTrace) => _ClassicCoverFallback(
            book: book,
            compact: compact,
          ),
        );
      }
      return CachedNetworkImage(
        imageUrl: trimmedUrl,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        placeholder: (context, url) => KitabiShimmer.box(
          width: double.infinity,
          height: double.infinity,
          borderRadius: 0,
        ),
        errorWidget: (context, url, error) => _ClassicCoverFallback(
          book: book,
          compact: compact,
        ),
      );
    }

    return ClipRRect(
      borderRadius: borderRadius,
      child: Material(
        type: MaterialType.transparency,
        child: buildImage(),
      ),
    );
  }
}

class _ClassicCoverFallback extends StatelessWidget {
  const _ClassicCoverFallback({
    required this.book,
    required this.compact,
  });

  final BookModel book;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.kitabiColors;
    final spineWidth = compact ? 10.0 : 14.0;

    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [
            palette.espressoDark,
            palette.espressoBrown,
            palette.espressoLight,
          ],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Embossed spine bar along the start edge
          PositionedDirectional(
            top: 0,
            bottom: 0,
            start: 0,
            width: spineWidth,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: palette.espressoDark,
                border: BorderDirectional(
                  end: BorderSide(
                    color: palette.honeyGold.withValues(alpha: 0.55),
                    width: 1.2,
                  ),
                ),
              ),
            ),
          ),
          // Framed hardcover typography
          Padding(
            padding: EdgeInsetsDirectional.fromSTEB(
              spineWidth + (compact ? 7 : 12),
              compact ? 10 : 16,
              compact ? 8 : 14,
              compact ? 10 : 16,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(compact ? 6 : 10),
                border: Border.all(
                  color: palette.honeyGold.withValues(alpha: 0.42),
                  width: 1,
                ),
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 8 : 14,
                  vertical: compact ? 8 : 12,
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final showAuthor =
                        constraints.maxHeight >= (compact ? 68.0 : 92.0);
                    final showIcon =
                        constraints.maxHeight >= (compact ? 92.0 : 120.0);

                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (showIcon) ...[
                          Icon(
                            PhosphorIconsRegular.bookOpen,
                            size: compact ? 16 : 22,
                            color: palette.honeyGoldLight,
                          ),
                          SizedBox(height: compact ? 5 : 8),
                        ],
                        Flexible(
                          child: Text(
                            book.title,
                            maxLines: compact ? 2 : 3,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: (compact
                                    ? theme.textTheme.labelMedium
                                    : theme.textTheme.titleMedium)
                                ?.copyWith(
                              color: palette.warmIvory,
                              fontWeight: FontWeight.w700,
                              height: 1.25,
                            ),
                          ),
                        ),
                        if (showAuthor) ...[
                          SizedBox(height: compact ? 5 : 8),
                          Container(
                            width: compact ? 22 : 32,
                            height: 1.2,
                            color: palette.honeyGold.withValues(alpha: 0.8),
                          ),
                          SizedBox(height: compact ? 4 : 6),
                          Text(
                            book.author,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: palette.honeyGoldLight,
                              fontSize: compact ? 10 : 11,
                            ),
                          ),
                        ],
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tactile warm-paper book catalog card with staggered entrance, hero cover,
/// category pill, animated favorite toggle, and overflow-safe metadata footer.
class BookCard extends StatelessWidget {
  const BookCard({
    super.key,
    required this.book,
    required this.index,
    required this.onTap,
    this.isFavorite = false,
    this.showFavoriteButton = true,
    this.onFavoriteTap,
  });

  final BookModel book;
  final int index;
  final VoidCallback onTap;
  final bool isFavorite;
  final bool showFavoriteButton;
  final VoidCallback? onFavoriteTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.kitabiColors;
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context);
    final categoryLabel = book.localizedCategoryName(locale);

    Widget buildCoverArea() {
      return Stack(
        fit: StackFit.expand,
        children: [
          Hero(
            tag: 'book-cover-${book.id}',
            child: BookCoverView(
              book: book,
              compact: true,
            ),
          ),
          // Subtle warm gradient at top so overlay pills stay legible on bright covers
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 52,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      palette.deepInk.withValues(alpha: 0.24),
                      palette.deepInk.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          PositionedDirectional(
            top: 8,
            start: 8,
            end: 8,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.topStart,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: palette.warmIvory.withValues(alpha: 0.93),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: palette.parchmentBorder,
                          width: 0.8,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: palette.deepInk.withValues(alpha: 0.08),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Text(
                        categoryLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: palette.espressoBrown,
                          fontWeight: FontWeight.w700,
                          fontSize: 10.5,
                          height: 1.15,
                        ),
                      ),
                    ),
                  ),
                ),
                if (showFavoriteButton) ...[
                  const SizedBox(width: 6),
                  _FavoriteHeartButton(
                    isFavorite: isFavorite,
                    tooltip: l10n.favoritesToggleTooltip,
                    onTap: onFavoriteTap,
                  ),
                ],
              ],
            ),
          ),
        ],
      );
    }

    final bottomContent = Padding(
      padding: const EdgeInsets.all(10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            book.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall?.copyWith(
              color: palette.deepInk,
              fontWeight: FontWeight.w700,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            book.author,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: palette.mutedSepia,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: _AvailabilityBadge(book: book),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 74),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerEnd,
                  child: _PriceBadge(priceLabel: l10n.formatPrice(book.price)),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    return StaggeredListItem(
      index: index,
      child: KitabiCard(
        padding: EdgeInsets.zero,
        animateEntrance: false,
        onTap: onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(KitabiTheme.cardRadius - 1),
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.hasBoundedHeight) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: buildCoverArea()),
                    bottomContent,
                  ],
                );
              }
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AspectRatio(
                    aspectRatio: 1.05,
                    child: buildCoverArea(),
                  ),
                  bottomContent,
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _FavoriteHeartButton extends StatefulWidget {
  const _FavoriteHeartButton({
    required this.isFavorite,
    required this.tooltip,
    required this.onTap,
  });

  final bool isFavorite;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  State<_FavoriteHeartButton> createState() => _FavoriteHeartButtonState();
}

class _FavoriteHeartButtonState extends State<_FavoriteHeartButton> {
  double _scale = 1.0;

  @override
  void didUpdateWidget(covariant _FavoriteHeartButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isFavorite != widget.isFavorite) {
      setState(() => _scale = widget.isFavorite ? 1.24 : 0.88);
    }
  }

  void _handleTap() {
    if (widget.onTap == null) return;
    setState(() => _scale = 1.22);
    widget.onTap!.call();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final activeColor = palette.error;
    final inactiveColor = palette.espressoBrown;

    return Tooltip(
      message: widget.tooltip,
      child: AnimatedScale(
        scale: _scale,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutBack,
        onEnd: () {
          if (mounted && _scale != 1.0) {
            setState(() => _scale = 1.0);
          }
        },
        child: Material(
          color: palette.warmIvory.withValues(alpha: 0.94),
          shape: CircleBorder(
            side: BorderSide(
              color: widget.isFavorite
                  ? activeColor.withValues(alpha: 0.35)
                  : palette.parchmentBorder,
              width: 1,
            ),
          ),
          elevation: 2,
          shadowColor: palette.deepInk.withValues(alpha: 0.16),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: widget.onTap != null ? _handleTap : null,
            child: SizedBox(
              width: 32,
              height: 32,
              child: Center(
                child: Icon(
                  widget.isFavorite
                      ? PhosphorIconsFill.heart
                      : PhosphorIconsRegular.heart,
                  size: 16,
                  color: widget.isFavorite ? activeColor : inactiveColor,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AvailabilityBadge extends StatelessWidget {
  const _AvailabilityBadge({required this.book});

  final BookModel book;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.kitabiColors;
    final l10n = context.l10n;

    final available = book.isAvailable;
    final background = available ? palette.successSoft : palette.errorSoft;
    final foreground = available ? palette.success : palette.error;
    final label = available
        ? l10n.catalogAvailableCount(book.availableQuantity)
        : l10n.catalogOutOfStock;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: foreground.withValues(alpha: 0.25),
          width: 0.8,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(
              color: foreground,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            maxLines: 1,
            style: theme.textTheme.labelSmall?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w700,
              fontSize: 10.5,
              height: 1.15,
            ),
          ),
        ],
      ),
    );
  }
}

class _PriceBadge extends StatelessWidget {
  const _PriceBadge({required this.priceLabel});

  final String priceLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.kitabiColors;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
      decoration: BoxDecoration(
        color: palette.honeyGoldSoft,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: palette.honeyGold.withValues(alpha: 0.45),
          width: 0.8,
        ),
      ),
      child: Text(
        priceLabel,
        maxLines: 1,
        style: theme.textTheme.labelSmall?.copyWith(
          color: palette.espressoDark,
          fontWeight: FontWeight.w700,
          fontSize: 11,
          height: 1.15,
        ),
      ),
    );
  }
}
