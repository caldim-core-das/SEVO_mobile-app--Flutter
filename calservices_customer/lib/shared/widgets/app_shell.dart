import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/booking/domain/cart_notifier.dart';
import '../../routing/app_router.dart';
import '../theme/app_colors.dart';

/// Main app shell with bottom navigation bar.
/// Wraps all primary tab destinations including dynamic Cart counter.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.child});

  final Widget child;

  static const _tabs = [
    _TabItem(
      label: 'Home',
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
      route: AppRoutes.home,
    ),
    _TabItem(
      label: 'Bookings',
      icon: Icons.calendar_today_outlined,
      activeIcon: Icons.calendar_today_rounded,
      route: AppRoutes.myBookings,
    ),
    _TabItem(
      label: 'Cart',
      icon: Icons.shopping_cart_outlined,
      activeIcon: Icons.shopping_cart_rounded,
      route: AppRoutes.cart,
      isCartTab: true,
    ),
    _TabItem(
      label: 'Support',
      icon: Icons.headset_mic_outlined,
      activeIcon: Icons.headset_mic_rounded,
      route: AppRoutes.support,
    ),
    _TabItem(
      label: 'Profile',
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
      route: AppRoutes.profile,
    ),
  ];

  int _currentIndex(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    for (int i = 0; i < _tabs.length; i++) {
      if (location == _tabs[i].route ||
          (i > 0 && location.startsWith(_tabs[i].route))) {
        return i;
      }
    }
    return 0;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentIndex = _currentIndex(context);
    final cartItems = ref.watch(cartProvider);
    final totalCartCount =
        cartItems.fold<int>(0, (sum, item) => sum + item.quantity);

    return Scaffold(
      // Explicitly disable the FAB geometry animation on this persistent
      // shell Scaffold. With go_router's ShellRoute nesting nearly every
      // screen inside this single Scaffold, rapid route pushes/pops (or a
      // rebuild from cartProvider changing the nav-bar badge) can land in
      // the same frame as the framework's own FAB transition animation,
      // which then tries to hit-test/lay out a RenderObject that has
      // already been disposed — surfacing as "RenderBox was not laid out"
      // / "Cannot hit test a render box that has never been laid out"
      // under _FloatingActionButtonTransition. This app never uses a FAB
      // here, so removing the animation removes the race entirely.
      floatingActionButtonAnimator: FloatingActionButtonAnimator.noAnimation,
      body: child,
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(color: AppColors.divider, width: 0.5),
          ),
        ),
        child: SafeArea(
          top: false,
          child: BottomNavigationBar(
            type: BottomNavigationBarType.fixed,
            backgroundColor: Colors.white,
            selectedItemColor: AppColors.primary,
            unselectedItemColor: AppColors.textSecondary,
            selectedFontSize: 11,
            unselectedFontSize: 11,
            currentIndex: currentIndex,
            onTap: (index) => context.go(_tabs[index].route),
            items: _tabs.map((tab) {
              Widget icon = Icon(tab.icon);
              Widget activeIcon = Icon(tab.activeIcon);

              if (tab.isCartTab && totalCartCount > 0) {
                icon = Badge.count(
                  count: totalCartCount,
                  backgroundColor: AppColors.primary,
                  textColor: Colors.white,
                  child: icon,
                );
                activeIcon = Badge.count(
                  count: totalCartCount,
                  backgroundColor: AppColors.primary,
                  textColor: Colors.white,
                  child: activeIcon,
                );
              }

              return BottomNavigationBarItem(
                icon: icon,
                activeIcon: activeIcon,
                label: tab.label,
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}

class _TabItem {
  const _TabItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.route,
    this.isCartTab = false,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final String route;
  final bool isCartTab;
}

