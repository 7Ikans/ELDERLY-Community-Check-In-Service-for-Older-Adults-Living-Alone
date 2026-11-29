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
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Profil Demo Aktif',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text('Nama: ${session.displayName}'),
                Text('Peran: ${session.role.label} (${session.role.apiValue})'),
                Text('User ID: ${session.userId}'),
                if (session.microCluster != null)
                  Text('Mikro-Klaster: ${session.microCluster}'),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.emeraldSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Header Otomatis Request HTTP:\n'
                    'x-demo-user-id: ${headers['x-demo-user-id']}\n'
                    'x-demo-role: ${headers['x-demo-role']}',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.emeraldDark,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Pintas Ganti Peran Demo',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Ubah peran aktif kapan saja untuk menguji hak akses dan tampilan tab.',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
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
                const SizedBox(height: 4),
                TextButton.icon(
                  key: const Key('settings-back-to-role-picker'),
                  onPressed: () {
                    ref.read(demoRoleProvider.notifier).clearRole();
                  },
                  icon: const Icon(Icons.arrow_back_rounded),
                  label: const Text('Kembali ke Halaman Pilih Peran Demo'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.cardSurface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: Text(
            'Catatan Non-Diagnostik: Aplikasi ini tidak memberikan diagnosis medis. Segera hubungi tenaga medis atau layanan darurat 112 bila ditemukan kondisi darurat saat kunjungan.',
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}
