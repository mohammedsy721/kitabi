import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/kitabi_widgets.dart';
import '../../../books/data/models/book_model.dart';
import '../../../books/presentation/widgets/book_card.dart';
import '../../../notifications/presentation/widgets/notification_bell_button.dart';
import '../../../wallet/presentation/widgets/customer_wallet_button.dart';
import '../cubit/favorites_cubit.dart';
import '../cubit/favorites_state.dart';

/// Borrower's curated reading shelf displaying favorited volumes with live
/// optimistic removal, pull-to-refresh, empty-state discovery CTA, and Hero
/// navigation to book details.
class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key, this.onExploreTap});

  final VoidCallback? onExploreTap;

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final cubit = context.read<FavoritesCubit>();
      if (cubit.state is FavoritesInitial) {
        cubit.loadFavorites();
      }
    });
  }

  void _showErrorSnackBar(BuildContext context, String message) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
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
                  message,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: palette.warmIvory,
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
    return BlocConsumer<FavoritesCubit, FavoritesState>(
      listenWhen: (previous, current) =>
          (current is FavoritesLoaded && current.actionError != null) ||
          (current is FavoritesError &&
              current.books.isNotEmpty &&
              previous != current),
      listener: (context, state) {
        if (state is FavoritesLoaded && state.actionError != null) {
          _showErrorSnackBar(context, state.actionError!);
          context.read<FavoritesCubit>().clearActionError();
        } else if (state is FavoritesError && state.books.isNotEmpty) {
          _showErrorSnackBar(context, state.message);
        }
      },
      builder: (context, state) {
        final showCount = state is FavoritesLoaded && state.books.isNotEmpty;

        return SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _FavoritesHeader(
                bookCount: state.books.length,
                showCount: showCount,
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  child: _buildBody(context, state),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context, FavoritesState state) {
    if (state is FavoritesInitial ||
        (state is FavoritesLoading && state.books.isEmpty)) {
      return const _FavoritesLoadingList(key: ValueKey('favorites_loading'));
    }

    if (state is FavoritesError && state.books.isEmpty) {
      return _FavoritesErrorState(
        key: const ValueKey('favorites_error'),
        message: state.message,
        onRetry: () => context.read<FavoritesCubit>().loadFavorites(),
      );
    }

    if (state.books.isEmpty) {
      return _FavoritesEmptyState(
        key: const ValueKey('favorites_empty'),
        onExploreTap: widget.onExploreTap,
        onRefresh: () => context.read<FavoritesCubit>().loadFavorites(),
      );
    }

    return _FavoritesGrid(
      key: const ValueKey('favorites_grid'),
      books: state.books,
      onRefresh: () => context.read<FavoritesCubit>().loadFavorites(),
    );
  }
}

class _FavoritesHeader extends StatelessWidget {
  const _FavoritesHeader({required this.bookCount, required this.showCount});

  final int bookCount;
  final bool showCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.kitabiColors;
    final l10n = context.l10n;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.favoritesTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.displaySmall?.copyWith(
                    color: palette.espressoBrown,
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      l10n.favoritesSubtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: palette.mutedSepia,
                      ),
                    ),
                    if (showCount)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 2.5,
                        ),
                        decoration: BoxDecoration(
                          color: palette.honeyGoldSoft,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: palette.honeyGold.withValues(alpha: 0.45),
                            width: 0.9,
                          ),
                        ),
                        child: Text(
                          l10n.catalogBooksCountLabel(bookCount),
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
              ],
            ),
          ),
          const SizedBox(width: 8),
          const CustomerWalletButton(
            key: ValueKey('favorites-wallet-btn'),
          ),
          const SizedBox(width: 8),
          const NotificationBellButton(),
        ],
      ),
    ).animate().fadeIn(duration: const Duration(milliseconds: 280));
  }
}

class _FavoritesLoadingList extends StatelessWidget {
  const _FavoritesLoadingList({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 116),
      itemCount: 5,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) => const KitabiShimmerBookCard(),
    );
  }
}

class _FavoritesGrid extends StatelessWidget {
  const _FavoritesGrid({
    super.key,
    required this.books,
    required this.onRefresh,
  });

  final List<BookModel> books;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;

    return RefreshIndicator(
      color: palette.espressoBrown,
      backgroundColor: palette.warmIvory,
      onRefresh: onRefresh,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final crossAxisCount = constraints.maxWidth >= 720 ? 3 : 2;
          return GridView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 116),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              childAspectRatio: 0.58,
            ),
            itemCount: books.length,
            itemBuilder: (context, index) {
              final book = books[index];
              return BookCard(
                key: ValueKey('favorite_book_${book.id}'),
                book: book,
                index: index,
                isFavorite: true,
                showFavoriteButton: true,
                onFavoriteTap: () =>
                    context.read<FavoritesCubit>().toggleFavorite(book),
                onTap: () => context.push('/books/${book.id}', extra: book),
              );
            },
          );
        },
      ),
    );
  }
}

class _FavoritesEmptyState extends StatelessWidget {
  const _FavoritesEmptyState({
    super.key,
    required this.onExploreTap,
    required this.onRefresh,
  });

  final VoidCallback? onExploreTap;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.kitabiColors;
    final l10n = context.l10n;

    return RefreshIndicator(
      color: palette.espressoBrown,
      backgroundColor: palette.warmIvory,
      onRefresh: onRefresh,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final minContentHeight = math.max(0.0, constraints.maxHeight - 132);
          return SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 116),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: minContentHeight),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: KitabiCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 28,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const _FavoritesEmptyCrest(),
                        const SizedBox(height: 20),
                        Text(
                          l10n.favoritesEmptyTitle,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineMedium?.copyWith(
                            color: palette.espressoBrown,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          l10n.favoritesEmptySubtitle,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: palette.mutedSepia,
                          ),
                        ),
                        const SizedBox(height: 24),
                        KitabiAnimatedButton(
                          label: l10n.favoritesExploreLibrary,
                          leadingIcon: PhosphorIconsRegular.books,
                          onPressed: onExploreTap,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _FavoritesEmptyCrest extends StatelessWidget {
  const _FavoritesEmptyCrest();

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;

    return SizedBox(
      width: 108,
      height: 108,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 104,
            height: 104,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: AlignmentDirectional.topStart,
                end: AlignmentDirectional.bottomEnd,
                colors: [palette.honeyGoldSoft, palette.softBeige],
              ),
              border: Border.all(color: palette.parchmentBorder, width: 1.2),
            ),
          ),
          Container(
                width: 78,
                height: 78,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: palette.warmIvory,
                  border: Border.all(
                    color: palette.honeyGold.withValues(alpha: 0.55),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: palette.espressoBrown.withValues(alpha: 0.08),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Icon(
                  PhosphorIconsRegular.bookBookmark,
                  size: 34,
                  color: palette.espressoBrown,
                ),
              )
              .animate()
              .scale(
                begin: const Offset(0.84, 0.84),
                end: const Offset(1, 1),
                duration: const Duration(milliseconds: 420),
                curve: Curves.easeOutBack,
              )
              .fadeIn(duration: const Duration(milliseconds: 300)),
          PositionedDirectional(
            top: 6,
            end: 6,
            child:
                Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: palette.warmIvory,
                        border: Border.all(
                          color: palette.error.withValues(alpha: 0.28),
                          width: 1.1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: palette.deepInk.withValues(alpha: 0.1),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        PhosphorIconsRegular.heart,
                        size: 16,
                        color: palette.error,
                      ),
                    )
                    .animate(delay: const Duration(milliseconds: 160))
                    .scale(
                      begin: const Offset(0.6, 0.6),
                      end: const Offset(1, 1),
                      duration: const Duration(milliseconds: 380),
                      curve: Curves.easeOutBack,
                    )
                    .fadeIn(duration: const Duration(milliseconds: 260)),
          ),
        ],
      ),
    );
  }
}

class _FavoritesErrorState extends StatelessWidget {
  const _FavoritesErrorState({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final l10n = context.l10n;

    return RefreshIndicator(
      color: palette.espressoBrown,
      backgroundColor: palette.warmIvory,
      onRefresh: onRetry,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final minContentHeight = math.max(0.0, constraints.maxHeight - 132);
          return SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 116),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: minContentHeight),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: KitabiErrorView(
                    message: message,
                    retryLabel: l10n.commonRetry,
                    onRetry: () => onRetry(),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
