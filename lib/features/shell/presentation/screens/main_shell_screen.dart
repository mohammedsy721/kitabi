import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kitabi/features/books/presentation/screens/books_catalog_screen.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/data/models/user_model.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/cubit/auth_state.dart';
import '../../../books/presentation/cubit/books_cubit.dart';
import '../../../books/presentation/cubit/books_state.dart';
import '../../../favorites/presentation/cubit/favorites_cubit.dart';
import '../../../favorites/presentation/cubit/favorites_state.dart';
import '../../../favorites/presentation/screens/favorites_screen.dart';
import '../../../notifications/presentation/cubit/notifications_cubit.dart';
import '../../../notifications/presentation/cubit/notifications_state.dart';
import '../../../notifications/presentation/widgets/in_app_notification_banner.dart';
import '../../../orders/presentation/cubit/borrower_orders_cubit.dart';
import '../../../orders/presentation/cubit/borrower_orders_state.dart';
import '../../../orders/presentation/cubit/owner_orders_cubit.dart';
import '../../../orders/presentation/cubit/owner_orders_state.dart';
import '../../../orders/presentation/screens/borrower_orders_screen.dart';
import '../../../orders/presentation/screens/owner_orders_screen.dart';
import '../../../profile/presentation/screens/profile_screen.dart';
import '../../../reports/presentation/cubit/reports_cubit.dart';
import '../../../reports/presentation/cubit/reports_state.dart';
import '../../../reports/presentation/screens/reports_screen.dart';
import '../../../wallet/presentation/cubit/owner_wallet_cubit.dart';
import '../../../wallet/presentation/cubit/owner_wallet_state.dart';
import '../../../wallet/presentation/cubit/wallet_cubit.dart';
import '../../../wallet/presentation/cubit/wallet_state.dart';
import '../widgets/page_sheet_nav_icon.dart';

class _ShellTabSpec {
  const _ShellTabSpec({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.page,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final Widget page;
}

/// Role-based navigation shell rendering 4 tailored tabs for Borrower vs.
/// Library Owner with a custom floating parchment bottom navigation bar.
class MainShellScreen extends StatefulWidget {
  const MainShellScreen({
    super.key,
    this.initialTabIndex = 0,
  });

  final int initialTabIndex;

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  late int _selectedIndex;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialTabIndex.clamp(0, 3);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _triggerInitialDataLoads();
    });
  }

  @override
  void didUpdateWidget(covariant MainShellScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTabIndex != widget.initialTabIndex) {
      setState(() {
        _selectedIndex = widget.initialTabIndex.clamp(0, 3);
      });
    }
  }

  void _triggerInitialDataLoads() {
    final user = context.read<AuthCubit>().currentUser;
    final booksCubit = context.read<BooksCubit>();
    if (booksCubit.state is BooksInitial) {
      booksCubit.loadCatalog();
    }

    if (user?.isBorrower == true) {
      final favoritesCubit = context.read<FavoritesCubit>();
      if (favoritesCubit.state is FavoritesInitial) {
        favoritesCubit.loadFavorites();
      }
      final ordersCubit = context.read<BorrowerOrdersCubit>();
      if (ordersCubit.state is BorrowerOrdersInitial) {
        ordersCubit.loadOrders(borrowerId: user?.id);
      }
      try {
        final walletCubit = context.read<WalletCubit>();
        if (walletCubit.state is WalletInitial) {
          walletCubit.loadWallet();
        }
      } catch (_) {}
    } else if (user?.isOwner == true) {
      final ownerOrdersCubit = context.read<OwnerOrdersCubit>();
      if (ownerOrdersCubit.state is OwnerOrdersInitial) {
        ownerOrdersCubit.loadOrders();
      }
      final reportsCubit = context.read<ReportsCubit>();
      if (reportsCubit.state is ReportsInitial) {
        reportsCubit.loadReport(role: user!.role, userId: user.id);
      }
      try {
        final ownerWalletCubit = context.read<OwnerWalletCubit>();
        if (ownerWalletCubit.state is OwnerWalletInitial) {
          ownerWalletCubit.loadRequests();
        }
      } catch (_) {}
    }

    if (user != null) {
      final notificationsCubit = context.read<NotificationsCubit>();
      if (notificationsCubit.state is NotificationsInitial) {
        notificationsCubit.loadNotifications(
          role: user.role,
          userId: user.id,
        );
      }
    }
  }

  List<_ShellTabSpec> _tabsForRole(UserRole role, AppLocalizations l10n) {
    if (role == UserRole.owner) {
      return <_ShellTabSpec>[
        _ShellTabSpec(
          label: l10n.navInventory,
          icon: PhosphorIconsRegular.package,
          activeIcon: PhosphorIconsFill.package,
          page: const BooksCatalogScreen(),
        ),
        _ShellTabSpec(
          label: l10n.navOrders,
          icon: PhosphorIconsRegular.clipboardText,
          activeIcon: PhosphorIconsFill.clipboardText,
          page: const OwnerOrdersScreen(
            key: ValueKey('owner_orders_screen'),
          ),
        ),
        _ShellTabSpec(
          label: l10n.navReports,
          icon: PhosphorIconsRegular.chartBar,
          activeIcon: PhosphorIconsFill.chartBar,
          page: const ReportsScreen(
            key: ValueKey('owner_reports'),
          ),
        ),
        _ShellTabSpec(
          label: l10n.navProfile,
          icon: PhosphorIconsRegular.userCircle,
          activeIcon: PhosphorIconsFill.userCircle,
          page: const ProfileScreen(),
        ),
      ];
    }

    return <_ShellTabSpec>[
      _ShellTabSpec(
        label: l10n.navLibrary,
        icon: PhosphorIconsRegular.books,
        activeIcon: PhosphorIconsFill.books,
        page: const BooksCatalogScreen(),
      ),
      _ShellTabSpec(
        label: l10n.navOrders,
        icon: PhosphorIconsRegular.clipboardText,
        activeIcon: PhosphorIconsFill.clipboardText,
        page: BorrowerOrdersScreen(
          key: const ValueKey('borrower_orders_screen'),
          onBrowseBooksTap: () => setState(() => _selectedIndex = 0),
        ),
      ),
      _ShellTabSpec(
        label: l10n.navFavorites,
        icon: PhosphorIconsRegular.heart,
        activeIcon: PhosphorIconsFill.heart,
        page: FavoritesScreen(
          onExploreTap: () => setState(() => _selectedIndex = 0),
        ),
      ),
      _ShellTabSpec(
        label: l10n.navProfile,
        icon: PhosphorIconsRegular.userCircle,
        activeIcon: PhosphorIconsFill.userCircle,
        page: const ProfileScreen(),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final l10n = context.l10n;

    return BlocConsumer<AuthCubit, AuthState>(
      listenWhen: (previous, current) => current is Authenticated,
      listener: (context, state) => _triggerInitialDataLoads(),
      builder: (context, authState) {
        final user = context.read<AuthCubit>().currentUser;
        if (user == null) {
          return Scaffold(
            body: DecoratedBox(
              decoration: BoxDecoration(gradient: palette.warmPaperGradient),
              child: const Center(child: CircularProgressIndicator()),
            ),
          );
        }

        final tabs = _tabsForRole(user.role, l10n);
        final activeIndex = _selectedIndex.clamp(0, tabs.length - 1);

        return Scaffold(
          extendBody: true,
          body: DecoratedBox(
            decoration: BoxDecoration(gradient: palette.warmPaperGradient),
            child: Stack(
              children: [
                Positioned.fill(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 280),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    child: KeyedSubtree(
                      key: ValueKey('${user.role.apiValue}_$activeIndex'),
                      child: tabs[activeIndex].page,
                    ),
                  ),
                ),
                const Align(
                  alignment: Alignment.topCenter,
                  child: InAppNotificationBanner(),
                ),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: _FloatingParchmentNavBar(
                    tabs: tabs,
                    selectedIndex: activeIndex,
                    onTap: (index) {
                      if (_selectedIndex != index) {
                        setState(() => _selectedIndex = index);
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _FloatingParchmentNavBar extends StatelessWidget {
  const _FloatingParchmentNavBar({
    required this.tabs,
    required this.selectedIndex,
    required this.onTap,
  });

  final List<_ShellTabSpec> tabs;
  final int selectedIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
          decoration: BoxDecoration(
            color: palette.warmIvory.withValues(alpha: 0.96),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: palette.parchmentBorder, width: 1.2),
            boxShadow: [
              BoxShadow(
                color: palette.espressoBrown.withValues(alpha: 0.14),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
              BoxShadow(
                color: palette.honeyGold.withValues(alpha: 0.08),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: List<Widget>.generate(tabs.length, (index) {
              final tab = tabs[index];
              final isSelected = index == selectedIndex;

              return Expanded(
                child: _NavBarItem(
                  tab: tab,
                  isSelected: isSelected,
                  palette: palette,
                  textTheme: theme.textTheme,
                  onTap: () => onTap(index),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _NavBarItem extends StatelessWidget {
  const _NavBarItem({
    required this.tab,
    required this.isSelected,
    required this.palette,
    required this.textTheme,
    required this.onTap,
  });

  final _ShellTabSpec tab;
  final bool isSelected;
  final KitabiPalette palette;
  final TextTheme textTheme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: isSelected,
      button: true,
      label: tab.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          decoration: BoxDecoration(
            gradient: isSelected
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      palette.espressoBrown,
                      palette.espressoDark,
                    ],
                  )
                : null,
            color: isSelected ? null : Colors.transparent,
            borderRadius: BorderRadius.circular(18),
            border: isSelected
                ? Border.all(
                    color: palette.honeyGold.withValues(alpha: 0.34),
                    width: 1,
                  )
                : null,
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: palette.espressoBrown.withValues(alpha: 0.22),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PageSheetNavIcon(
                icon: tab.icon,
                activeIcon: tab.activeIcon,
                isSelected: isSelected,
              ),
              const SizedBox(height: 3),
              Text(
                tab.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: textTheme.labelSmall?.copyWith(
                  color: isSelected ? palette.warmIvory : palette.mutedSepia,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
