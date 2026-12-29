import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/kitabi_widgets.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../favorites/presentation/cubit/favorites_cubit.dart';
import '../../../favorites/presentation/cubit/favorites_state.dart';
import '../../../notifications/presentation/widgets/notification_bell_button.dart';
import '../../../orders/presentation/cubit/borrow_cart_cubit.dart';
import '../../../wallet/presentation/widgets/customer_wallet_button.dart';
import '../../../wallet/presentation/widgets/owner_wallet_button.dart';
import '../../data/models/book_model.dart';
import '../../data/models/category_model.dart';
import '../cubit/books_cubit.dart';
import '../cubit/books_state.dart';
import '../widgets/animated_search_bar.dart';
import '../widgets/book_card.dart';
import '../widgets/category_chip_bar.dart';

/// Warm-paper catalog screen featuring role-aware header greeting, debounced
/// real-time search, category chip filtering, pull-to-refresh 2-column book
/// grid, shimmer skeletons, empty/error states, and owner Add Book action.
class BooksCatalogScreen extends StatefulWidget {
  const BooksCatalogScreen({super.key});

  @override
  State<BooksCatalogScreen> createState() => _BooksCatalogScreenState();
}

class _BooksCatalogScreenState extends State<BooksCatalogScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    final booksCubit = context.read<BooksCubit>();
    _searchController = TextEditingController(text: booksCubit.searchQuery);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final currentBooksCubit = context.read<BooksCubit>();
      if (currentBooksCubit.state is BooksInitial) {
        currentBooksCubit.loadCatalog();
      }

      final user = context.read<AuthCubit>().currentUser;
      final favoritesCubit = context.read<FavoritesCubit>();
      if (user?.isBorrower == true &&
          favoritesCubit.state is FavoritesInitial) {
        favoritesCubit.loadFavorites();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _resolveFirstName(String? rawName, AppLocalizations l10n) {
    final trimmed = rawName?.trim() ?? '';
    if (trimmed.isEmpty) return l10n.appName;

    final segments = trimmed
        .split('/')
        .map((segment) => segment.trim())
        .where((segment) => segment.isNotEmpty)
        .toList();
    if (segments.isEmpty) return l10n.appName;

    final preferredSegment = !l10n.isArabic && segments.length > 1
        ? segments[1]
        : segments.first;
    final words = preferredSegment
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();
    return words.isEmpty ? l10n.appName : words.first;
  }

  void _showSnackBar(
    BuildContext context, {
    required String message,
    required IconData icon,
    bool isError = false,
  }) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final foreground = palette.warmIvory;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 94),
          backgroundColor: isError ? palette.error : palette.espressoBrown,
          content: Row(
            children: [
              Icon(icon, size: 18, color: foreground),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: foreground,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }

  void _resetFilters() {
    _searchController.clear();
    context.read<BooksCubit>().resetFilters();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final l10n = context.l10n;

    final user = context.watch<AuthCubit>().currentUser;
    final isOwner = user?.isOwner ?? false;
    final favoritesCubit = context.watch<FavoritesCubit>();
    final cartCount = isOwner
        ? 0
        : context.select<BorrowCartCubit, int>((cubit) => cubit.totalCount);
    final firstName = _resolveFirstName(user?.name, l10n);

    return BlocListener<FavoritesCubit, FavoritesState>(
      listenWhen: (previous, current) {
        if (current is! FavoritesLoaded || current.actionError == null) {
          return false;
        }
        final prevError = previous is FavoritesLoaded
            ? previous.actionError
            : null;
        return current.actionError != prevError;
      },
      listener: (context, state) {
        if (state is FavoritesLoaded && state.actionError != null) {
          _showSnackBar(
            context,
            message: state.actionError!,
            icon: PhosphorIconsRegular.warningCircle,
            isError: true,
          );
          context.read<FavoritesCubit>().clearActionError();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Stack(
          children: [
            SafeArea(
              bottom: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                    child: _CatalogHeader(
                      greeting: l10n.catalogGreeting(firstName),
                      subtitle: isOwner
                          ? l10n.catalogOwnerSubtitle
                          : l10n.catalogBorrowerSubtitle,
                      extraAction: isOwner
                          ? const OwnerWalletRequestsButton(
                              key: ValueKey('owner-catalog-wallet-btn'),
                            )
                          : Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const CustomerWalletButton(
                                  key: ValueKey('catalog-wallet-btn'),
                                ),
                                const SizedBox(width: 8),
                                _BasketBadgeButton(
                                  count: cartCount,
                                  tooltip: l10n.cartBasketTooltip,
                                  onTap: () => context.push(AppRoutes.cart),
                                ),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: AnimatedSearchBar(
                      controller: _searchController,
                      onChanged: (query) =>
                          context.read<BooksCubit>().search(query),
                      onClear: () => context.read<BooksCubit>().search(''),
                    ),
                  ),
                  const SizedBox(height: 12),
                  BlocBuilder<BooksCubit, BooksState>(
                    builder: (context, booksState) {
                      final categories = switch (booksState) {
                        BooksLoading(:final categories) => categories,
                        BooksLoaded(:final categories) => categories,
                        BooksError(:final categories) => categories,
                        BooksInitial() => const <CategoryModel>[],
                      };
                      final selectedCategoryId = switch (booksState) {
                        BooksLoading(:final selectedCategoryId) =>
                          selectedCategoryId,
                        BooksLoaded(:final selectedCategoryId) =>
                          selectedCategoryId,
                        BooksError(:final selectedCategoryId) =>
                          selectedCategoryId,
                        BooksInitial() => null,
                      };

                      return CategoryChipBar(
                        categories: categories,
                        selectedCategoryId: selectedCategoryId,
                        onSelected: (id) =>
                            context.read<BooksCubit>().selectCategory(id),
                      );
                    },
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: BlocBuilder<BooksCubit, BooksState>(
                      builder: (context, booksState) {
                        return RefreshIndicator(
                          color: palette.espressoBrown,
                          backgroundColor: palette.warmIvory,
                          onRefresh: () =>
                              context.read<BooksCubit>().refreshCatalog(),
                          child: CustomScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            slivers: _buildBodySlivers(
                              context,
                              booksState: booksState,
                              isOwner: isOwner,
                              favoritesCubit: favoritesCubit,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            if (isOwner)
              SafeArea(
                top: false,
                child: Align(
                  alignment: AlignmentDirectional.bottomEnd,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(
                      end: 20,
                      bottom: 92,
                    ),
                    child: _OwnerAddBookPill(
                      label: l10n.catalogAddBook,
                      onPressed: () => context.push(AppRoutes.addBook),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildBodySlivers(
    BuildContext context, {
    required BooksState booksState,
    required bool isOwner,
    required FavoritesCubit favoritesCubit,
  }) {
    final l10n = context.l10n;

    switch (booksState) {
      case BooksInitial():
      case BooksLoading():
        return const <Widget>[
          SliverPadding(
            padding: EdgeInsets.fromLTRB(20, 6, 20, 116),
            sliver: _CatalogLoadingSliverGrid(),
          ),
        ];

      case BooksError(:final message, :final books):
        if (books.isEmpty) {
          return <Widget>[
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 116),
              sliver: SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: KitabiErrorView(
                    title: l10n.catalogLoadErrorTitle,
                    message: message,
                    retryLabel: l10n.commonRetry,
                    onRetry: () => context.read<BooksCubit>().loadCatalog(),
                  ),
                ),
              ),
            ),
          ];
        }
        return <Widget>[
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 10),
            sliver: SliverToBoxAdapter(
              child: KitabiErrorView(
                title: l10n.catalogLoadErrorTitle,
                message: message,
                retryLabel: l10n.commonRetry,
                onRetry: () => context.read<BooksCubit>().loadCatalog(),
              ),
            ),
          ),
          _buildBooksGridSliver(
            context,
            books: books,
            isOwner: isOwner,
            favoritesCubit: favoritesCubit,
          ),
        ];

      case BooksLoaded(:final books):
        if (books.isEmpty) {
          return <Widget>[
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 116),
              sliver: SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: KitabiEmptyView(
                    icon: PhosphorIconsRegular.bookBookmark,
                    title: l10n.catalogEmptyTitle,
                    subtitle: l10n.catalogEmptySubtitle,
                    actionLabel: l10n.catalogResetFilters,
                    actionIcon: PhosphorIconsRegular.arrowCounterClockwise,
                    onAction: _resetFilters,
                    useCard: false,
                  ),
                ),
              ),
            ),
          ];
        }
        return <Widget>[
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 8),
            sliver: SliverToBoxAdapter(
              child: _CatalogCountBar(
                countLabel: l10n.catalogBooksCountLabel(books.length),
              ),
            ),
          ),
          _buildBooksGridSliver(
            context,
            books: books,
            isOwner: isOwner,
            favoritesCubit: favoritesCubit,
          ),
        ];
    }
  }

  Widget _buildBooksGridSliver(
    BuildContext context, {
    required List<BookModel> books,
    required bool isOwner,
    required FavoritesCubit favoritesCubit,
  }) {
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(20, 2, 20, 116),
      sliver: SliverGrid.builder(
        itemCount: books.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 14,
          crossAxisSpacing: 14,
          childAspectRatio: 0.58,
        ),
        itemBuilder: (context, index) {
          final book = books[index];
          return BookCard(
            key: ValueKey<int>(book.id),
            book: book,
            index: index,
            showFavoriteButton: !isOwner,
            isFavorite: favoritesCubit.isFavorite(book.id),
            onFavoriteTap: () =>
                context.read<FavoritesCubit>().toggleFavorite(book),
            onTap: () => context.push('/books/${book.id}', extra: book),
          );
        },
      ),
    );
  }
}

class _BasketBadgeButton extends StatelessWidget {
  const _BasketBadgeButton({
    required this.count,
    required this.tooltip,
    required this.onTap,
  });

  final int count;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);

    return Tooltip(
      message: tooltip,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: palette.warmIvory,
            shape: CircleBorder(
              side: BorderSide(
                color: count > 0
                    ? palette.honeyGold
                    : palette.parchmentBorder,
                width: 1.2,
              ),
            ),
            child: InkWell(
              key: const ValueKey('catalog-basket-btn'),
              onTap: onTap,
              customBorder: const CircleBorder(),
              child: SizedBox(
                width: 40,
                height: 40,
                child: Icon(
                  PhosphorIconsRegular.shoppingBag,
                  size: 20,
                  color: palette.espressoBrown,
                ),
              ),
            ),
          ),
          if (count > 0)
            PositionedDirectional(
              top: -3,
              end: -3,
              child: IgnorePointer(
                child: TweenAnimationBuilder<double>(
                  key: ValueKey('basket-badge-$count'),
                  tween: Tween<double>(begin: 0.65, end: 1.0),
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutBack,
                  builder: (context, scale, child) {
                    return Transform.scale(scale: scale, child: child);
                  },
                  child: Container(
                    key: const ValueKey('catalog-basket-badge'),
                    constraints: const BoxConstraints(
                      minWidth: 18,
                      minHeight: 18,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: palette.honeyGold,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: palette.warmIvory,
                        width: 1.4,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      count > 99 ? '99+' : '$count',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: palette.deepInk,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        height: 1.1,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CatalogHeader extends StatelessWidget {
  const _CatalogHeader({
    required this.greeting,
    required this.subtitle,
    this.extraAction,
  });

  final String greeting;
  final String subtitle;
  final Widget? extraAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.kitabiColors;

    return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    greeting,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      color: palette.espressoBrown,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: palette.mutedSepia,
                    ),
                  ),
                ],
              ),
            ),
            if (extraAction != null) ...[
              const SizedBox(width: 8),
              extraAction!,
            ],
            const SizedBox(width: 8),
            const NotificationBellButton(),
          ],
        )
        .animate()
        .fadeIn(
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
        )
        .slideY(
          begin: -0.06,
          end: 0,
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
        );
  }
}

class _CatalogCountBar extends StatelessWidget {
  const _CatalogCountBar({required this.countLabel});

  final String countLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.kitabiColors;

    return Row(
      children: [
        Icon(PhosphorIconsRegular.books, size: 15, color: palette.honeyGold),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            countLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelMedium?.copyWith(
              color: palette.mutedSepia,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _CatalogLoadingSliverGrid extends StatelessWidget {
  const _CatalogLoadingSliverGrid();

  @override
  Widget build(BuildContext context) {
    return SliverGrid.builder(
      itemCount: 6,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        childAspectRatio: 0.58,
      ),
      itemBuilder: (context, index) => const _BookCardSkeleton(),
    );
  }
}

class _BookCardSkeleton extends StatelessWidget {
  const _BookCardSkeleton();

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;

    return Container(
      decoration: BoxDecoration(
        color: palette.warmIvory,
        borderRadius: BorderRadius.circular(KitabiTheme.cardRadius),
        border: Border.all(color: palette.parchmentBorder),
        boxShadow: palette.cardShadows,
      ),
      clipBehavior: Clip.antiAlias,
      child: KitabiShimmer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: Container(color: palette.shimmerBase)),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    height: 14,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: palette.shimmerBase,
                      borderRadius: BorderRadius.circular(7),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    height: 11,
                    width: 96,
                    decoration: BoxDecoration(
                      color: palette.shimmerBase,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Container(
                        height: 20,
                        width: 64,
                        decoration: BoxDecoration(
                          color: palette.shimmerBase,
                          borderRadius: BorderRadius.circular(7),
                        ),
                      ),
                      const Spacer(),
                      Container(
                        height: 20,
                        width: 44,
                        decoration: BoxDecoration(
                          color: palette.shimmerBase,
                          borderRadius: BorderRadius.circular(7),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OwnerAddBookPill extends StatefulWidget {
  const _OwnerAddBookPill({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  State<_OwnerAddBookPill> createState() => _OwnerAddBookPillState();
}

class _OwnerAddBookPillState extends State<_OwnerAddBookPill> {
  bool _isPressed = false;

  void _setPressed(bool pressed) {
    if (mounted && _isPressed != pressed) {
      setState(() => _isPressed = pressed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.kitabiColors;

    return Semantics(
          button: true,
          label: widget.label,
          child: GestureDetector(
            onTapDown: (_) => _setPressed(true),
            onTapUp: (_) {
              _setPressed(false);
              widget.onPressed();
            },
            onTapCancel: () => _setPressed(false),
            child: AnimatedScale(
              scale: _isPressed ? 0.94 : 1.0,
              duration: const Duration(milliseconds: 140),
              curve: Curves.easeOutCubic,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 13,
                ),
                decoration: BoxDecoration(
                  color: palette.espressoBrown,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: palette.honeyGold.withValues(alpha: 0.65),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: palette.espressoBrown.withValues(alpha: 0.28),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      PhosphorIconsRegular.plus,
                      size: 18,
                      color: palette.honeyGoldLight,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      widget.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: palette.warmIvory,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        )
        .animate()
        .fadeIn(duration: const Duration(milliseconds: 300))
        .scale(
          begin: const Offset(0.86, 0.86),
          end: const Offset(1, 1),
          duration: const Duration(milliseconds: 340),
          curve: Curves.easeOutBack,
        );
  }
}
