import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/demo_role.dart';
import '../../core/network/api_client.dart';
import '../../core/providers/demo_role_provider.dart';
import '../../core/theme/theme.dart';
import '../alerts/alerts_provider.dart';
import '../alerts/dispatch_dashboard.dart';
import '../alerts/dispatch_provider.dart';
import '../alerts/full_screen_alarm_page.dart';
import '../alerts/resolve_alert_sheet.dart';

class AlertsTab extends ConsumerWidget {
  const AlertsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(demoRoleProvider);
    final alertsAsync = ref.watch(alertsFutureProvider);
    final textTheme = Theme.of(context).textTheme;

    if (session == null) {
      return const SizedBox.shrink();
    }

    final isFamily = session.role == UserRole.family;

    return RefreshIndicator(
      color: AppColors.emeraldPrimary,
      onRefresh: () => ref.refresh(alertsFutureProvider.future),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Tindak Lanjut Kasus',
                  style: textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              if (!isFamily)
                FilledButton.icon(
                  key: const Key('simulate-alert-button'),
                  onPressed: () async {
                    try {
                      final created = await ref
                          .read(alertsRepositoryProvider)
                          .simulateDemoAlert();
                      ref
                          .read(dispatchProvider.notifier)
                          .updateState(DispatchState.searching);
                      ref.invalidate(alertsFutureProvider);
                      if (!context.mounted) return;
                      await Navigator.of(context).push(
                        MaterialPageRoute<bool>(
                          builder: (_) => FullScreenAlarmPage(
                            alertId: created.id,
                            elderName: created.elder.name,
                            address: created.elder.address,
                            alertType: created.title,
                            vitalSnapshot: created.vitalSnapshot,
                          ),
                        ),
                      );
                    } catch (e) {
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            e.toString().replaceFirst('Exception: ', ''),
                          ),
                          backgroundColor: AppColors.statusMerah,
                        ),
                      );
                    }
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.statusMerah,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    shape: const StadiumBorder(),
                  ),
                  icon: const Icon(Icons.notifications_active, size: 16),
                  label: const Text(
                    'Simulasi Alarm',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          alertsAsync.when(
            data: (alerts) {
              if (alerts.isEmpty) {
                return const Card(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Text(
                      'Belum ada peringatan dini saat ini. Semua lansia terpantau aman.',
                    ),
                  ),
                );
              }

              return Column(
                children: [
                  for (final alert in alerts) ...[
                    _AlertCard(
                      alert: alert,
                      isFamily: isFamily,
                      onOpenAlarm: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<bool>(
                            builder: (_) => FullScreenAlarmPage(
                              alertId: alert.id,
                              elderName: alert.elder.name,
                              address: alert.elder.address,
                              alertType: alert.title,
                              vitalSnapshot: alert.vitalSnapshot,
                            ),
                          ),
                        );
                      },
                      onQuickClaim: () async {
                        try {
                          await ref
                              .read(alertsRepositoryProvider)
                              .claimAlert(alert.id);
                          ref
                              .read(dispatchProvider.notifier)
                              .updateState(DispatchState.claimed);
                          ref.invalidate(alertsFutureProvider);
                          ref.invalidate(eldersFutureProvider);
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Kasus diklaim! Menuju lokasi.'),
                              backgroundColor: AppColors.emeraldDark,
                            ),
                          );
                        } catch (e) {
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                e.toString().replaceFirst('Exception: ', ''),
                              ),
                              backgroundColor: AppColors.statusMerah,
                            ),
                          );
                        }
                      },
                      onResolve: () =>
                          showResolveAlertSheet(context, ref, alert),
                      onOpenDispatch: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                FamilyDispatchDashboard(alert: alert),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
              );
            },
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: CircularProgressIndicator(
                  color: AppColors.emeraldPrimary,
                ),
              ),
            ),
            error: (err, _) => Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Gagal memuat peringatan',
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      err.toString().replaceFirst('Exception: ', ''),
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () => ref.invalidate(alertsFutureProvider),
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Coba Muat Ulang'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AlertCard extends StatelessWidget {
  const _AlertCard({
    required this.alert,
    required this.isFamily,
    required this.onOpenAlarm,
    required this.onQuickClaim,
    required this.onResolve,
    required this.onOpenDispatch,
  });

  final AlertItem alert;
  final bool isFamily;
  final VoidCallback onOpenAlarm;
  final VoidCallback onQuickClaim;
  final VoidCallback onResolve;
  final VoidCallback onOpenDispatch;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isResolved = alert.state == 'RESOLVED';
    final isClaimed = alert.state == 'CLAIMED';

    final bgColor = isResolved
        ? AppColors.emeraldSoft
        : isClaimed
            ? AppColors.amberSoft
            : AppColors.redSoft;
    final borderColor = isResolved
        ? AppColors.emeraldBorder
        : isClaimed
            ? AppColors.amberBorder
            : AppColors.redBorder;
    final badgeColor = isResolved
        ? AppColors.emeraldDark
        : isClaimed
            ? AppColors.amberText
            : AppColors.redText;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor, width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  isResolved
                      ? 'SELESAI (${alert.visitOutcome ?? "AMAN"})'
                      : isClaimed
                          ? 'DIKLAIM — MENUJU LOKASI'
                          : 'PERINGATAN AKTIF (SEARCHING)',
                  style: textTheme.labelSmall?.copyWith(
                    color: badgeColor,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '${alert.elder.name} — ${alert.elder.address}',
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            alert.title,
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (alert.claimedBy != null && !isResolved) ...[
            const SizedBox(height: 4),
            Text(
              'Ditangani oleh: ${alert.claimedBy!.name}',
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.amberText,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          if (alert.resolutionNotes != null && isResolved) ...[
            const SizedBox(height: 4),
            Text(
              'Catatan: ${alert.resolutionNotes!}',
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.emeraldDark,
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (isFamily) ...[
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: Key('open-dispatch-btn-${alert.id}'),
                onPressed: onOpenDispatch,
                style: FilledButton.styleFrom(
                  backgroundColor: isResolved
                      ? AppColors.emeraldPrimary
                      : AppColors.navyDark,
                ),
                icon: const Icon(Icons.radar_rounded, size: 18),
                label: Text(
                  isResolved
                      ? 'Lihat Ringkasan Penanganan'
                      : 'Buka Live Dispatch (3-State)',
                ),
              ),
            ),
          ] else if (!isResolved) ...[
            if (!isClaimed)
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      key: Key('open-alarm-btn-${alert.id}'),
                      onPressed: onOpenAlarm,
                      style: OutlinedButton.styleFrom(
                        backgroundColor: Colors.white,
                      ),
                      child: const Text('Layar Alarm'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      key: Key('claim-alert-btn-${alert.id}'),
                      onPressed: onQuickClaim,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.navyDark,
                      ),
                      child: const Text('Klaim Kasus'),
                    ),
                  ),
                ],
              )
            else
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      key: Key('open-dispatch-btn-${alert.id}'),
                      onPressed: onOpenDispatch,
                      style: OutlinedButton.styleFrom(
                        backgroundColor: Colors.white,
                      ),
                      child: const Text('Lihat Dispatch'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      key: Key('resolve-alert-btn-${alert.id}'),
                      onPressed: onResolve,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.emeraldPrimary,
                      ),
                      child: const Text('Tutup Kasus'),
                    ),
                  ),
                ],
              ),
          ],
        ],
      ),
    );
  }
}
