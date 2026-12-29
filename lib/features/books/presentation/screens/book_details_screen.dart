import 'dart:io';
import 'dart:ui';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/kitabi_widgets.dart';
import '../../../../core/widgets/library_location_card.dart';
import '../../../../core/widgets/sham_cash_widgets.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../favorites/presentation/cubit/favorites_cubit.dart';
import '../../../favorites/presentation/cubit/favorites_state.dart';
import '../../../orders/data/models/order_enums.dart';
import '../../../orders/presentation/cubit/borrow_cart_cubit.dart';
import '../../../wallet/presentation/cubit/wallet_cubit.dart';
import '../../../wallet/presentation/cubit/wallet_state.dart';
import '../../data/models/book_model.dart';
import '../cubit/books_cubit.dart';
import '../widgets/book_card.dart';

/// Detailed warm-paper presentation of a single [BookModel], featuring a
/// collapsible blurred-parchment [SliverAppBar] with Hero cover art, live
/// favorite synchronization, key metrics strip, and role-aware bottom bar.
class BookDetailsScreen extends StatefulWidget {
  const BookDetailsScreen({super.key, required this.bookId, this.initialBook});

  final int bookId;
  final BookModel? initialBook;

  @override
  State<BookDetailsScreen> createState() => _BookDetailsScreenState();
}

class _BookDetailsScreenState extends State<BookDetailsScreen> {
  BookModel? _book;
  bool _isLoading = false;
  bool _notFound = false;

  @override
  void initState() {
    super.initState();

    if (widget.initialBook != null) {
      _book = widget.initialBook;
    } else {
      _isLoading = true;
      _loadBookById();
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final user = context.read<AuthCubit>().currentUser;
      final favoritesCubit = context.read<FavoritesCubit>();
      if (user?.isBorrower == true &&
          favoritesCubit.state is FavoritesInitial) {
        favoritesCubit.loadFavorites();
      }
    });
  }

  @override
  void didUpdateWidget(covariant BookDetailsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.bookId != widget.bookId ||
        oldWidget.initialBook != widget.initialBook) {
      if (widget.initialBook != null) {
        setState(() {
          _book = widget.initialBook;
          _isLoading = false;
          _notFound = false;
        });
      } else {
        setState(() {
          _book = null;
          _isLoading = true;
          _notFound = false;
        });
        _loadBookById();
      }
    }
  }

  Future<void> _loadBookById() async {
    final loaded = await context.read<BooksCubit>().getBookById(widget.bookId);
    if (!mounted) return;
    setState(() {
      _book = loaded;
      _isLoading = false;
      _notFound = loaded == null;
    });
  }

  void _handleBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.home);
    }
  }

  void _showNoticeSnackBar(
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

  void _showAddedToBasketSnackBar(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final foreground = palette.warmIvory;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
          backgroundColor: palette.espressoBrown,
          content: Row(
            children: [
              Icon(
                PhosphorIconsRegular.checkCircle,
                size: 18,
                color: palette.honeyGoldLight,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n.bookDetailsAddedToast,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: foreground,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: () {
                  ScaffoldMessenger.of(context).hideCurrentSnackBar();
                  if (mounted) {
                    context.push(AppRoutes.cart);
                  }
                },
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  child: Text(
                    l10n.bookDetailsViewBasket,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: palette.honeyGoldLight,
                      fontWeight: FontWeight.w700,
                    ),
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
    final locale = Localizations.localeOf(context);

    final user = context.watch<AuthCubit>().currentUser;
    final isOwner = user?.isOwner ?? false;
    final favoritesCubit = context.watch<FavoritesCubit>();
    final cachedBook = _book;
    final liveBook = cachedBook == null
        ? null
        : (context.select<BooksCubit, BookModel?>(
              (cubit) => cubit.findCachedBookById(cachedBook.id),
            ) ??
            cachedBook);
    final book = liveBook;
    final isInCart = !isOwner &&
        book != null &&
        context.select<BorrowCartCubit, bool>(
          (cubit) => cubit.containsBook(book.id),
        );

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
          _showNoticeSnackBar(
            context,
            message: state.actionError!,
            icon: PhosphorIconsRegular.warningCircle,
            isError: true,
          );
          context.read<FavoritesCubit>().clearActionError();
        }
      },
      child: Scaffold(
        backgroundColor: palette.parchmentCream,
        body: DecoratedBox(
          decoration: BoxDecoration(gradient: palette.warmPaperGradient),
          child: _buildBody(
            context,
            book: book,
            isOwner: isOwner,
            favoritesCubit: favoritesCubit,
            palette: palette,
            theme: theme,
            l10n: l10n,
            locale: locale,
          ),
        ),
        bottomNavigationBar: book == null
            ? null
            : _StickyBottomActionBar(
                book: book,
                isOwner: isOwner,
                isInCart: isInCart,
                onViewBasketTap: () => context.push(AppRoutes.cart),
                onBorrowTap: () {
                  final added = context.read<BorrowCartCubit>().addBook(book);
                  if (added) {
                    _showAddedToBasketSnackBar(context);
                  } else {
                    final errorMsg =
                        context.read<BorrowCartCubit>().state.errorMessage;
                    if (errorMsg != null) {
                      _showNoticeSnackBar(
                        context,
                        message: errorMsg,
                        icon: PhosphorIconsRegular.warningCircle,
                      );
                      context.read<BorrowCartCubit>().clearFeedback();
                    }
                  }
                },
              ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context, {
    required BookModel? book,
    required bool isOwner,
    required FavoritesCubit favoritesCubit,
    required KitabiPalette palette,
    required ThemeData theme,
    required AppLocalizations l10n,
    required Locale locale,
  }) {
    if (_isLoading) {
      return _BookDetailsShimmerView(onBack: () => _handleBack(context));
    }

    if (_notFound || book == null) {
      return SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  _AppBarCircleButton(
                    onTap: () => _handleBack(context),
                    child: const BackButtonIcon(),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      l10n.bookDetailsTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: palette.espressoBrown,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: KitabiCard(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 68,
                          height: 68,
                          decoration: BoxDecoration(
                            color: palette.softBeige,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: palette.honeyGold.withValues(alpha: 0.5),
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            PhosphorIconsRegular.bookOpen,
                            size: 30,
                            color: palette.espressoBrown,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          l10n.bookDetailsNotFound,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: palette.espressoBrown,
                          ),
                        ),
                        const SizedBox(height: 18),
                        KitabiAnimatedButton(
                          label: l10n.commonRetry,
                          variant: KitabiButtonVariant.secondary,
                          enableShimmer: false,
                          leadingIcon: PhosphorIconsRegular.arrowsClockwise,
                          onPressed: () {
                            setState(() {
                              _isLoading = true;
                              _notFound = false;
                            });
                            _loadBookById();
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final isFavorite = favoritesCubit.state is FavoritesInitial
        ? book.isFavorite
        : favoritesCubit.isFavorite(book.id);

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          expandedHeight: 310,
          pinned: true,
          stretch: true,
          backgroundColor: palette.parchmentCream,
          surfaceTintColor: Colors.transparent,
          leadingWidth: 64,
          leading: Center(
            child: _AppBarCircleButton(
              onTap: () => _handleBack(context),
              child: const BackButtonIcon(),
            ),
          ),
          actions: [
            if (!isOwner)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 12),
                child: Center(
                  child: _DetailsFavoriteButton(
                    isFavorite: isFavorite,
                    tooltip: l10n.favoritesToggleTooltip,
                    onTap: () =>
                        context.read<FavoritesCubit>().toggleFavorite(book),
                  ),
                ),
              ),
          ],
          flexibleSpace: LayoutBuilder(
            builder: (context, constraints) {
              final topPadding = MediaQuery.paddingOf(context).top;
              final collapsedThreshold = topPadding + kToolbarHeight + 28;
              final isCollapsed =
                  constraints.biggest.height <= collapsedThreshold;

              return FlexibleSpaceBar(
                centerTitle: true,
                titlePadding: const EdgeInsetsDirectional.only(
                  start: 64,
                  end: 64,
                  bottom: 16,
                ),
                title: AnimatedOpacity(
                  opacity: isCollapsed ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 180),
                  child: Text(
                    book.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: palette.espressoBrown,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                background: _BlurredHeroCoverBackdrop(book: book),
              );
            },
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          sliver: SliverList.list(
            children: [
              // 1) Category pill + Availability status pill
              StaggeredListItem(
                index: 0,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _CategoryBadgePill(
                      label: book.localizedCategoryName(locale),
                    ),
                    _AvailabilityStatusPill(
                      isAvailable: book.isAvailable,
                      label: book.isAvailable
                          ? l10n.catalogAvailableCount(book.availableQuantity)
                          : l10n.catalogOutOfStock,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // 2) Book Title + Author row
              StaggeredListItem(
                index: 1,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      book.title,
                      style: theme.textTheme.displaySmall?.copyWith(
                        color: palette.deepInk,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          PhosphorIconsRegular.penNib,
                          size: 17,
                          color: palette.honeyGold,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l10n.bookDetailsByAuthor(book.author),
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: palette.mutedSepia,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // 3) Key Metrics Strip
              StaggeredListItem(
                index: 2,
                child: KitabiCard(
                  animateEntrance: false,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 16,
                  ),
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _MetricTile(
                            icon: PhosphorIconsRegular.coins,
                            label: l10n.bookDetailsPriceLabel,
                            value: l10n.formatPrice(book.price),
                            accentColor: palette.honeyGold,
                          ),
                        ),
                        VerticalDivider(
                          color: palette.parchmentBorder,
                          width: 16,
                          thickness: 1,
                          indent: 4,
                          endIndent: 4,
                        ),
                        Expanded(
                          child: _MetricTile(
                            icon: PhosphorIconsRegular.books,
                            label: l10n.bookDetailsAvailableLabel,
                            value: '${book.availableQuantity}',
                            accentColor: book.isAvailable
                                ? palette.success
                                : palette.error,
                          ),
                        ),
                        VerticalDivider(
                          color: palette.parchmentBorder,
                          width: 16,
                          thickness: 1,
                          indent: 4,
                          endIndent: 4,
                        ),
                        Expanded(
                          child: _MetricTile(
                            icon: PhosphorIconsRegular.bookmarkSimple,
                            label: l10n.bookDetailsCategoryLabel,
                            value: book.localizedCategoryName(locale),
                            accentColor: palette.espressoBrown,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 22),

              // 4) Description section
              StaggeredListItem(
                index: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.bookDetailsAboutHeading,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: palette.espressoBrown,
                      ),
                    ),
                    const SizedBox(height: 10),
                    KitabiCard(
                      animateEntrance: false,
                      padding: const EdgeInsets.all(18),
                      backgroundColor: palette.warmIvory.withValues(
                        alpha: 0.85,
                      ),
                      child: Text(
                        book.description,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: palette.deepInk,
                          height: 1.65,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // 5) Real Library Location Card (visible to customers & owners)
              if (book.hasLibraryInfo) ...[
                const SizedBox(height: 22),
                StaggeredListItem(
                  index: 4,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.mapLibraryLocationHeading,
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: palette.espressoBrown,
                        ),
                      ),
                      const SizedBox(height: 10),
                      LibraryLocationCard(
                        libraryName: book.libraryName,
                        libraryAddress: book.libraryLocation,
                      ),
                    ],
                  ),
                ),
              ],

              // 6) Preferred Payment Method Selector (Borrowers only)
              if (!isOwner) ...[
                const SizedBox(height: 22),
                StaggeredListItem(
                  index: 5,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.authPaymentLabel,
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: palette.espressoBrown,
                        ),
                      ),
                      const SizedBox(height: 10),
                      KitabiCard(
                        animateEntrance: false,
                        padding: const EdgeInsets.all(16),
                        child: Builder(
                          builder: (context) {
                            double walletBalance =
                                context
                                    .watch<AuthCubit>()
                                    .currentUser
                                    ?.walletBalance ??
                                0.0;
                            try {
                              final walletState = context
                                  .watch<WalletCubit>()
                                  .state;
                              if (walletState is WalletLoaded) {
                                walletBalance = walletState.balance;
                              }
                            } catch (_) {}
                            return PaymentMethodSelectorSection(
                              selectedMethod: context.select<
                                  BorrowCartCubit,
                                  OrderPaymentMethod
                              >((cubit) => cubit.state.selectedPaymentMethod),
                              onMethodChanged: (method) => context
                                  .read<BorrowCartCubit>()
                                  .setPaymentMethod(method),
                              keyPrefix: 'book',
                              showHeader: false,
                              walletBalance: walletBalance,
                              requiredOrderTotal: book.price,
                              onTopupWalletTap: () =>
                                  context.push(AppRoutes.wallet),
                            );
                          },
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
    );
  }
}

class _BlurredHeroCoverBackdrop extends StatelessWidget {
  const _BlurredHeroCoverBackdrop({required this.book});

  final BookModel book;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final trimmedCover = book.resolvedCoverUrl;
    final hasCover = trimmedCover != null && trimmedCover.isNotEmpty;

    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                palette.softBeige,
                palette.honeyGoldSoft.withValues(alpha: 0.65),
                palette.parchmentCream,
              ],
            ),
          ),
        ),
        if (hasCover)
          Opacity(
            opacity: 0.28,
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
              child: !kIsWeb && AppConfig.isLocalFilePath(trimmedCover)
                  ? Image.file(
                      File(AppConfig.toLocalFilePath(trimmedCover)),
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    )
                  : CachedNetworkImage(
                      imageUrl: trimmedCover,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => const SizedBox.shrink(),
                      errorWidget: (context, url, error) =>
                          const SizedBox.shrink(),
                    ),
            ),
          ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                palette.parchmentCream.withValues(alpha: 0.32),
                palette.parchmentCream.withValues(alpha: 0.58),
                palette.parchmentCream,
              ],
            ),
          ),
        ),
        SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.only(top: 16, bottom: 20),
            child: Center(
              child: Container(
                width: 152,
                height: 222,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: palette.espressoBrown.withValues(alpha: 0.24),
                      blurRadius: 24,
                      offset: const Offset(0, 12),
                    ),
                    BoxShadow(
                      color: palette.honeyGold.withValues(alpha: 0.16),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Hero(
                  tag: 'book-cover-${book.id}',
                  child: BookCoverView(
                    book: book,
                    borderRadius: BorderRadius.circular(14),
                    compact: false,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AppBarCircleButton extends StatelessWidget {
  const _AppBarCircleButton({required this.onTap, required this.child});

  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;

    return Material(
      color: palette.warmIvory.withValues(alpha: 0.92),
      shape: CircleBorder(
        side: BorderSide(color: palette.parchmentBorder, width: 1.1),
      ),
      elevation: 2,
      shadowColor: palette.warmShadow,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 40,
          height: 40,
          child: Center(
            child: IconTheme(
              data: IconThemeData(color: palette.espressoBrown, size: 20),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailsFavoriteButton extends StatefulWidget {
  const _DetailsFavoriteButton({
    required this.isFavorite,
    required this.tooltip,
    required this.onTap,
  });

  final bool isFavorite;
  final String tooltip;
  final VoidCallback onTap;

  @override
  State<_DetailsFavoriteButton> createState() => _DetailsFavoriteButtonState();
}

class _DetailsFavoriteButtonState extends State<_DetailsFavoriteButton> {
  double _scale = 1.0;

  @override
  void didUpdateWidget(covariant _DetailsFavoriteButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isFavorite != widget.isFavorite) {
      setState(() => _scale = widget.isFavorite ? 1.24 : 0.88);
    }
  }

  void _handleTap() {
    setState(() => _scale = 1.22);
    widget.onTap();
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
          color: palette.warmIvory.withValues(alpha: 0.92),
          shape: CircleBorder(
            side: BorderSide(
              color: widget.isFavorite
                  ? activeColor.withValues(alpha: 0.35)
                  : palette.parchmentBorder,
              width: 1.1,
            ),
          ),
          elevation: 2,
          shadowColor: palette.warmShadow,
          child: InkWell(
            onTap: _handleTap,
            customBorder: const CircleBorder(),
            child: SizedBox(
              width: 40,
              height: 40,
              child: Center(
                child: Icon(
                  widget.isFavorite
                      ? PhosphorIconsFill.heart
                      : PhosphorIconsRegular.heart,
                  size: 20,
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

class _CategoryBadgePill extends StatelessWidget {
  const _CategoryBadgePill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.kitabiColors;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: palette.softBeige,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: palette.parchmentBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            PhosphorIconsRegular.tag,
            size: 14,
            color: palette.espressoBrown,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelMedium?.copyWith(
                color: palette.espressoBrown,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AvailabilityStatusPill extends StatelessWidget {
  const _AvailabilityStatusPill({
    required this.isAvailable,
    required this.label,
  });

  final bool isAvailable;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.kitabiColors;

    final background = isAvailable ? palette.successSoft : palette.errorSoft;
    final foreground = isAvailable ? palette.success : palette.error;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: foreground.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: foreground,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelMedium?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.accentColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.kitabiColors;

    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 18, color: accentColor),
        const SizedBox(height: 6),
        Text(
          value,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium?.copyWith(
            color: palette.deepInk,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: theme.textTheme.labelSmall?.copyWith(
            color: palette.mutedSepia,
          ),
        ),
      ],
    );
  }
}

class _StickyBottomActionBar extends StatelessWidget {
  const _StickyBottomActionBar({
    required this.book,
    required this.isOwner,
    required this.isInCart,
    required this.onBorrowTap,
    required this.onViewBasketTap,
  });

  final BookModel book;
  final bool isOwner;
  final bool isInCart;
  final VoidCallback onBorrowTap;
  final VoidCallback onViewBasketTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.kitabiColors;
    final l10n = context.l10n;

    return DecoratedBox(
          decoration: BoxDecoration(
            color: palette.warmIvory,
            border: Border(
              top: BorderSide(color: palette.parchmentBorder, width: 1.1),
            ),
            boxShadow: [
              BoxShadow(
                color: palette.warmShadow,
                blurRadius: 16,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: isOwner
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                l10n.bookDetailsAvailableLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: palette.mutedSepia,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            _AvailabilityStatusPill(
                              isAvailable: book.isAvailable,
                              label: book.isAvailable
                                  ? l10n.catalogAvailableCount(
                                      book.availableQuantity,
                                    )
                                  : l10n.catalogOutOfStock,
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        KitabiAnimatedButton(
                          key: const ValueKey('book-details-edit-btn'),
                          label: l10n.bookDetailsEditBtn,
                          leadingIcon: PhosphorIconsRegular.pencilSimple,
                          height: 48,
                          expanded: true,
                          enableShimmer: false,
                          onPressed: () => context.push(
                            AppRoutes.editBookPath(book.id),
                            extra: book,
                          ),
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        ConstrainedBox(
                          constraints: const BoxConstraints(minWidth: 78),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.bookDetailsPriceLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: palette.mutedSepia,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                l10n.formatPrice(book.price),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  color: palette.espressoBrown,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: KitabiAnimatedButton(
                            key: const ValueKey('book-details-borrow-cta'),
                            label: isInCart
                                ? l10n.bookDetailsAddedToBasket
                                : (book.isAvailable
                                    ? l10n.bookDetailsRequestBorrow
                                    : l10n.catalogOutOfStock),
                            leadingIcon: isInCart
                                ? PhosphorIconsRegular.checkCircle
                                : (book.isAvailable
                                    ? PhosphorIconsRegular.bookOpen
                                    : PhosphorIconsRegular.prohibit),
                            variant: isInCart
                                ? KitabiButtonVariant.accent
                                : KitabiButtonVariant.primary,
                            expanded: true,
                            onPressed: isInCart
                                ? onViewBasketTap
                                : (book.isAvailable ? onBorrowTap : null),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        )
        .animate()
        .fadeIn(duration: const Duration(milliseconds: 280))
        .slideY(
          begin: 0.16,
          end: 0,
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
        );
  }
}

class _BookDetailsShimmerView extends StatelessWidget {
  const _BookDetailsShimmerView({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _AppBarCircleButton(onTap: onBack, child: const BackButtonIcon()),
            const SizedBox(height: 16),
            Center(
              child: KitabiShimmer.box(
                width: 152,
                height: 222,
                borderRadius: 14,
              ),
            ),
            const SizedBox(height: 26),
            Row(
              children: [
                KitabiShimmer.box(width: 110, height: 28, borderRadius: 999),
                const SizedBox(width: 10),
                KitabiShimmer.box(width: 96, height: 28, borderRadius: 999),
              ],
            ),
            const SizedBox(height: 16),
            KitabiShimmer.line(width: double.infinity, height: 26),
            const SizedBox(height: 10),
            KitabiShimmer.line(width: 180, height: 16),
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: palette.warmIvory,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: palette.parchmentBorder),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: KitabiShimmer.box(height: 52, borderRadius: 10),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: KitabiShimmer.box(height: 52, borderRadius: 10),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: KitabiShimmer.box(height: 52, borderRadius: 10),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            KitabiShimmer.line(width: 140, height: 20),
            const SizedBox(height: 12),
            KitabiShimmer.line(width: double.infinity, height: 14),
            const SizedBox(height: 8),
            KitabiShimmer.line(width: double.infinity, height: 14),
            const SizedBox(height: 8),
            KitabiShimmer.line(width: 240, height: 14),
          ],
        ),
      ),
    );
  }
}
