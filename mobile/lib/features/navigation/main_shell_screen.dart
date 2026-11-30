import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/demo_role.dart';
import '../../core/network/websocket_service.dart';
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
          label: 'Piket',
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

    // Aktifkan koneksi WebSocket real-time untuk menerima telemetri & alarm dari Smartband
    ref.watch(webSocketServiceProvider);
    final wsStatus = ref.watch(wsConnectionStatusProvider);
    final wsDotColor = wsStatus == WsConnectionStatus.connected
        ? AppColors.emeraldPrimary
        : wsStatus == WsConnectionStatus.connecting
            ? AppColors.statusKuning
            : AppColors.slate400;

    final tabs = _tabsForRole(session.role);
    final rawIndex = ref.watch(activeTabIndexProvider);
    final currentIndex = rawIndex.clamp(0, tabs.length - 1);
    final activeTab = tabs[currentIndex];

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 60,
        titleSpacing: 16,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              activeTab.label,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 1),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: wsDotColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'RT-01 • ${session.role.label} • ${session.displayName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.slateMuted,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: InkWell(
              key: const Key('appbar-switch-role-button'),
              onTap: () => showRoleSwitcherSheet(context, ref),
              borderRadius: BorderRadius.circular(999),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: AppColors.emeraldSoft,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: AppColors.emeraldBorder),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.swap_horiz_rounded,
                      size: 15,
                      color: AppColors.emeraldDark,
                    ),
                    SizedBox(width: 5),
                    Text(
                      'Ganti Peran',
                      style: TextStyle(
                        color: AppColors.emeraldDark,
                        fontWeight: FontWeight.w700,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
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
              color: AppColors.navyDark.withValues(alpha: 0.06),
              blurRadius: 20,
              offset: const Offset(0, -6),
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
