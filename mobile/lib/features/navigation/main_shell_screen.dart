import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/demo_role.dart';
import '../../core/providers/demo_role_provider.dart';
import '../../core/theme/theme.dart';
import '../tabs/alerts_tab.dart';
import '../tabs/history_tab.dart';
import '../tabs/home_tab.dart';
import '../tabs/roster_checkin_tab.dart';
import '../tabs/settings_tab.dart';
import 'role_switcher_sheet.dart';

class _RbacTabItem {
  const _RbacTabItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.page,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final Widget page;
}

class MainShellScreen extends ConsumerWidget {
  const MainShellScreen({super.key});

  List<_RbacTabItem> _tabsForRole(UserRole role) {
    return <_RbacTabItem>[
      _RbacTabItem(
        label: role.homeTabLabel,
        icon: Icons.home_outlined,
        selectedIcon: Icons.home_rounded,
        page: const HomeTab(),
      ),
      if (role.hasRosterTab)
        const _RbacTabItem(
          label: 'Piket & Kunjungan',
          icon: Icons.calendar_today_outlined,
          selectedIcon: Icons.calendar_today_rounded,
          page: RosterCheckinTab(),
        ),
      const _RbacTabItem(
        label: 'Peringatan',
        icon: Icons.notifications_none_rounded,
        selectedIcon: Icons.notifications_active_rounded,
        page: AlertsTab(),
      ),
      const _RbacTabItem(
        label: 'Riwayat',
        icon: Icons.bar_chart_rounded,
        selectedIcon: Icons.bar_chart_rounded,
        page: HistoryTab(),
      ),
      const _RbacTabItem(
        label: 'Pengaturan',
        icon: Icons.tune_rounded,
        selectedIcon: Icons.tune_rounded,
        page: SettingsTab(),
      ),
    ];
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(demoRoleProvider);
    if (session == null) {
      return const SizedBox.shrink();
    }

    final tabs = _tabsForRole(session.role);
    final rawIndex = ref.watch(activeTabIndexProvider);
    final currentIndex = rawIndex.clamp(0, tabs.length - 1);
    final activeTab = tabs[currentIndex];

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(activeTab.label),
            Text(
              '${session.role.label} • ${session.displayName}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.emeraldPrimary,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: ActionChip(
              key: const Key('appbar-switch-role-button'),
              avatar: const Icon(
                Icons.swap_horiz_rounded,
                size: 16,
                color: AppColors.emeraldDark,
              ),
              label: const Text(
                'Ganti Peran',
                style: TextStyle(
                  color: AppColors.emeraldDark,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
              backgroundColor: AppColors.emeraldSoft,
              side: const BorderSide(color: AppColors.emeraldBorder),
              shape: const StadiumBorder(),
              onPressed: () => showRoleSwitcherSheet(context, ref),
            ),
          ),
        ],
      ),
      body: IndexedStack(
        index: currentIndex,
        children: tabs.map((tab) => tab.page).toList(),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.cardSurface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: const Border(
            top: BorderSide(color: AppColors.borderSubtle),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 14,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: NavigationBar(
          selectedIndex: currentIndex,
          onDestinationSelected: (index) {
            ref.read(activeTabIndexProvider.notifier).setIndex(index);
          },
          destinations: [
            for (final tab in tabs)
              NavigationDestination(
                icon: Icon(tab.icon),
                selectedIcon: Icon(tab.selectedIcon),
                label: tab.label,
              ),
          ],
        ),
      ),
    );
  }
}
