// lib/core/widgets/main_shell_scaffold.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'app_header.dart';
import 'app_bottom_nav_bar.dart';
import '../../core/constants/app_colors.dart';
import '../../core/providers/user_role_provider.dart';

class MainShellScaffold extends ConsumerWidget {
  final StatefulNavigationShell navigationShell;

  const MainShellScaffold({super.key, required this.navigationShell});

  // Seller branches: dashboard(0), scan(1), history(2), settlement(3)
  static const _sellerTabs = <NavTabItem>[
    NavTabItem(
      branchIndex: 0,
      icon: Icons.grid_view_rounded,
      label: 'DASHBOARD',
    ),
    NavTabItem(
      branchIndex: 1,
      icon: Icons.qr_code_scanner_rounded,
      label: 'SCAN',
    ),
    NavTabItem(branchIndex: 2, icon: Icons.history_rounded, label: 'HISTORY'),
    NavTabItem(
      branchIndex: 3,
      icon: Icons.account_balance_wallet_rounded,
      label: 'SETTLEMENT',
    ),
  ];

  // Creators only see their dashboard and bookings (the history branch
  // renders creator bookings when the role is influencer).
  static const _creatorTabs = <NavTabItem>[
    NavTabItem(
      branchIndex: 0,
      icon: Icons.grid_view_rounded,
      label: 'DASHBOARD',
    ),
    NavTabItem(branchIndex: 2, icon: Icons.event_note_rounded, label: 'BOOKINGS'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isCreator = ref.watch(isCreatorProvider).valueOrNull == true;
    final tabs = isCreator ? _creatorTabs : _sellerTabs;

    return Scaffold(
      backgroundColor: AppColors.surface,
      // Shared Header
      appBar: const AppHeader(),
      // Screen Body (Main content is here)
      body: navigationShell,
      // Translucent or Floating Bottom Nav
      bottomNavigationBar: AppBottomNavBar(
        currentIndex: navigationShell.currentIndex,
        items: tabs,
        onTap: (index) {
          navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          );
        },
      ),
    );
  }
}
