import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/demo_role.dart';
import '../../core/network/api_client.dart';
import '../../core/providers/demo_role_provider.dart';
import '../../core/theme/theme.dart';

class SettingsTab extends ConsumerWidget {
  const SettingsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(demoRoleProvider);
    final apiClient = ref.watch(apiClientProvider);
    final textTheme = Theme.of(context).textTheme;

    if (session == null) {
      return const SizedBox.shrink();
    }

    final headers = apiClient.buildHeaders();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Text(
          'Pengaturan Wilayah RT',
          style: textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'RT-01 — Ekosistem Elderly',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Pengguna Aktif: ${session.displayName} (${session.role.label})',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                if (session.microCluster != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Mikro-Klaster: ${session.microCluster}',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.emeraldDark,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        // Kartu Navy Gelap terinspirasi desain Pengaturan Wilayah RT
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.navyDark,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Header Otomatis Request HTTP (Mode Demo)',
                style: textTheme.bodySmall?.copyWith(
                  color: Colors.white70,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'x-demo-user-id: ${headers['x-demo-user-id']}',
                style: textTheme.titleSmall?.copyWith(
                  color: AppColors.statusHijau,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                'x-demo-role: ${headers['x-demo-role']}',
                style: textTheme.titleSmall?.copyWith(
                  color: AppColors.statusHijau,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Batas Waktu Tunggu Relawan Utama',
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Otomatis oper ke relawan cadangan bila belum diklaim',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '3 Menit ›',
                  style: textTheme.titleSmall?.copyWith(
                    color: AppColors.emeraldPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Pintas Ganti Peran Demo',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                for (final role in UserRole.values) ...[
                  if (role == session.role)
                    FilledButton.icon(
                      key: Key('settings-role-${role.apiValue}'),
                      onPressed: null,
                      icon: const Icon(Icons.check_circle_outline),
                      label: Text('${role.label} (Aktif)'),
                    )
                  else
                    OutlinedButton.icon(
                      key: Key('settings-role-${role.apiValue}'),
                      onPressed: () {
                        ref.read(demoRoleProvider.notifier).selectRole(role);
                      },
                      icon: const Icon(Icons.swap_horiz_rounded),
                      label: Text('Pindah ke ${role.label}'),
                    ),
                  const SizedBox(height: 8),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: AppColors.redSoft,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.redBorder),
          ),
          child: TextButton.icon(
            key: const Key('settings-back-to-role-picker'),
            onPressed: () {
              ref.read(demoRoleProvider.notifier).clearRole();
            },
            style: TextButton.styleFrom(
              foregroundColor: AppColors.redText,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            icon: const Icon(Icons.logout_rounded),
            label: const Text(
              'Kembali ke Halaman Pilih Peran Demo',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Catatan Non-Diagnostik: Aplikasi ini tidak memberikan diagnosis medis. Segera hubungi tenaga medis atau layanan darurat 112 bila ditemukan kondisi darurat.',
          style: textTheme.bodySmall?.copyWith(
            color: AppColors.textSecondary,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}
