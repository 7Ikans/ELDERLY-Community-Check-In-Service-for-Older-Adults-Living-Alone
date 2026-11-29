import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/demo_role.dart';
import '../../core/network/api_client.dart';
import '../../core/providers/demo_role_provider.dart';
import '../../core/theme/theme.dart';

class HomeTab extends ConsumerWidget {
  const HomeTab({super.key});

  Color _statusColor(String code) {
    switch (code) {
      case 'MERAH':
        return AppColors.statusMerah;
      case 'KUNING':
        return AppColors.statusKuning;
      default:
        return AppColors.statusHijau;
    }
  }

  String _statusLabel(String code) {
    switch (code) {
      case 'MERAH':
        return 'Kritis';
      case 'KUNING':
        return 'Waspada';
      default:
        return 'Aman';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(demoRoleProvider);
    final eldersAsync = ref.watch(eldersFutureProvider);
    final textTheme = Theme.of(context).textTheme;

    if (session == null) {
      return const SizedBox.shrink();
    }

    return RefreshIndicator(
      color: AppColors.emeraldPrimary,
      onRefresh: () => ref.refresh(eldersFutureProvider.future),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.emeraldSoft,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.emeraldBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Halo, ${session.displayName}',
                  style: textTheme.titleMedium?.copyWith(
                    color: AppColors.emeraldDark,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  session.role == UserRole.volunteer
                      ? 'Cakupan ${session.microCluster ?? "Mikro-Klaster"} • Data Minimization aktif (riwayat medis & foto relawan lain disembunyikan).'
                      : session.role == UserRole.adminRt
                          ? 'Dasbor Komunitas RT-01 • Menampilkan seluruh lansia terdaftar.'
                          : 'Pantauan Keluarga • Menampilkan status non-diagnostik lansia keluarga Anda.',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.emeraldDark,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Daftar Lansia Terpantau',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              IconButton(
                tooltip: 'Muat ulang',
                onPressed: () => ref.invalidate(eldersFutureProvider),
                icon: const Icon(
                  Icons.refresh_rounded,
                  color: AppColors.emeraldPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          eldersAsync.when(
            data: (elders) {
              if (elders.isEmpty) {
                return const Card(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Text(
                      'Belum ada data lansia pada cakupan peran ini.',
                    ),
                  ),
                );
              }
              return Column(
                children: [
                  for (final elder in elders) ...[
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 12,
                                  height: 12,
                                  decoration: BoxDecoration(
                                    color: _statusColor(
                                      elder.currentStatusColor,
                                    ),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    '${elder.name} (${elder.age} th)',
                                    style: textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _statusColor(
                                      elder.currentStatusColor,
                                    ).withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    _statusLabel(elder.currentStatusColor),
                                    style: textTheme.labelSmall?.copyWith(
                                      color: _statusColor(
                                        elder.currentStatusColor,
                                      ),
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${elder.address} • ${elder.microCluster}',
                              style: textTheme.bodySmall?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                _MetricChip(
                                  label: elder.monitoringMode ==
                                          'CONTINGENCY_VISIT_ONLY'
                                      ? 'Mode Kunjungan Saja'
                                      : (elder.deviceOnline == true
                                          ? 'Gelang Online (${elder.deviceBattery ?? 0}%)'
                                          : 'Gelang Offline'),
                                ),
                                if (elder.latestBpm != null)
                                  _MetricChip(
                                    label: 'BPM ${elder.latestBpm}',
                                  ),
                                if (elder.latestSpo2 != null)
                                  _MetricChip(
                                    label: 'SpO2 ${elder.latestSpo2}%',
                                  ),
                                if (elder.latestTemp != null)
                                  _MetricChip(
                                    label:
                                        'Suhu ${elder.latestTemp!.toStringAsFixed(1)}°C',
                                  ),
                              ],
                            ),
                            if (elder.medicalHistory != null) ...[
                              const SizedBox(height: 10),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceBackground,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  elder.medicalHistory!,
                                  style: textTheme.bodySmall?.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ] else if (session.role == UserRole.volunteer) ...[
                              const SizedBox(height: 10),
                              Text(
                                'Catatan kesehatan sensitif disembunyikan (Data Minimization).',
                                style: textTheme.labelSmall?.copyWith(
                                  color: AppColors.emeraldDark,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
              );
            },
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(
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
                      'Belum terhubung ke server lokal',
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Pastikan backend berjalan di port 3000 agar data lansia dari database dapat dimuat.',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () => ref.invalidate(eldersFutureProvider),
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

class _MetricChip extends StatelessWidget {
  const _MetricChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.emeraldSoft,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: AppColors.emeraldDark,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}
