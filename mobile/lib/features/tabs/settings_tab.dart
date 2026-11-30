import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/demo_role.dart';
import '../../core/network/api_client.dart';
import '../../core/network/websocket_service.dart';
import '../../core/providers/demo_role_provider.dart';
import '../../core/theme/theme.dart';

class SettingsTab extends ConsumerStatefulWidget {
  const SettingsTab({super.key});

  @override
  ConsumerState<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends ConsumerState<SettingsTab> {
  int _escalationMinutes = 3;
  bool _maxSirenEnabled = true;
  bool _quietHoursEnabled = false;

  void _cycleEscalationMinutes() {
    setState(() {
      if (_escalationMinutes == 1) {
        _escalationMinutes = 3;
      } else if (_escalationMinutes == 3) {
        _escalationMinutes = 5;
      } else {
        _escalationMinutes = 1;
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Batas waktu klaim diperbarui: $_escalationMinutes Menit.',
        ),
      ),
    );
  }

  Future<void> _copyInviteCode() async {
    const code = 'RT01-SMG';
    await Clipboard.setData(const ClipboardData(text: code));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Kode undangan RT01-SMG disalin.'),
        backgroundColor: AppColors.emeraldDark,
      ),
    );
  }

  Future<void> _showServerUrlDialog() async {
    final currentUrl = ref.read(apiBaseUrlProvider);
    final controller = TextEditingController(
      text: currentUrl.replaceAll('/api/v1', ''),
    );

    final nextUrl = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Alamat Server Backend'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Gunakan IP LAN komputer (mis. http://192.168.1.10:3000) bila menjalankan aplikasi di HP fisik pada WiFi yang sama.',
              style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                hintText: 'http://192.168.1.10:3000',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              ref.read(apiBaseUrlProvider.notifier).reset();
              Navigator.of(dialogContext).pop();
            },
            child: const Text('Reset Default'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (nextUrl != null && nextUrl.trim().isNotEmpty && mounted) {
      ref.read(apiBaseUrlProvider.notifier).setServerUrl(nextUrl);
      ref.invalidate(eldersFutureProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Server diperbarui: ${ref.read(apiBaseUrlProvider)}',
          ),
          backgroundColor: AppColors.emeraldDark,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(demoRoleProvider);
    final apiClient = ref.watch(apiClientProvider);
    final apiBaseUrl = ref.watch(apiBaseUrlProvider);
    final wsStatus = ref.watch(wsConnectionStatusProvider);
    final textTheme = Theme.of(context).textTheme;

    if (session == null) {
      return const SizedBox.shrink();
    }

    final headers = apiClient.buildHeaders();
    final isVolunteer = session.role == UserRole.volunteer;
    final isFamily = session.role == UserRole.family;

    final pageTitle = isVolunteer
        ? 'Profil & Nada Alarm'
        : isFamily
            ? 'Pengaturan Keluarga'
            : 'Pengaturan Wilayah RT';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Text(
          pageTitle,
          style: textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 14),
        if (isVolunteer) ...[
          // Profil Relawan ala Group-22.png
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    session.displayName,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Utama ${session.microCluster ?? "Klaster A"}  |  ✓ WA 0812-3456-0002 Aktif',
                    style: const TextStyle(
                      color: AppColors.emeraldDark,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: SwitchListTile(
              value: _maxSirenEnabled,
              activeThumbColor: AppColors.emeraldPrimary,
              title: const Text(
                'Nada Sirine Darurat Maksimal',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
              ),
              subtitle: const Text(
                'Tetap berbunyi nyaring meski HP mode hening',
                style: TextStyle(fontSize: 12, color: AppColors.slateMuted),
              ),
              onChanged: (v) => setState(() => _maxSirenEnabled = v),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    _maxSirenEnabled
                        ? 'Uji nada sirine darurat aktif (Volume Maksimal).'
                        : 'Nada sirine mengikuti mode suara perangkat.',
                  ),
                  backgroundColor: AppColors.navyDark,
                ),
              );
            },
            icon: const Icon(Icons.volume_up_rounded, size: 18),
            label: const Text('Coba Bunyikan Nada Alarm Darurat'),
          ),
        ] else if (isFamily) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'RT-01 — Akses Wali Keluarga',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Wali Aktif: ${session.displayName}',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.slateMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: SwitchListTile(
              value: _quietHoursEnabled,
              activeThumbColor: AppColors.emeraldPrimary,
              title: const Text(
                'Jam Tenang Notifikasi Rutin',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
              ),
              subtitle: const Text(
                'Heningkan notif check-in rutin 22.00–06.00 (Darurat tetap bunyi)',
                style: TextStyle(fontSize: 12, color: AppColors.slateMuted),
              ),
              onChanged: (v) => setState(() => _quietHoursEnabled = v),
            ),
          ),
        ] else ...[
          // Pengaturan Wilayah RT ala Group-16.png
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'RT 01 / RW 02 — Kel. Srondol Wetan',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Ketua RT: ${session.displayName}',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.slateMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.navyDark,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Kode Undangan Aplikasi Warga',
                        style: TextStyle(
                          color: Color(0xFF94A3B8),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 5),
                      Text(
                        'RT01-SMG',
                        style: TextStyle(
                          color: Color(0xFF34D399),
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: _copyInviteCode,
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColors.navy800,
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: AppColors.navy700),
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  child: const Text(
                    'Salin Kode',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: _cycleEscalationMinutes,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Batas Waktu Tunggu Relawan Utama',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Otomatis oper ke cadangan bila belum diklaim',
                            style: TextStyle(
                              color: AppColors.slateMuted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '$_escalationMinutes Menit ›',
                      style: const TextStyle(
                        color: AppColors.emeraldPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Koneksi Backend & Live Smartband',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: wsStatus == WsConnectionStatus.connected
                            ? AppColors.emeraldSoft
                            : wsStatus == WsConnectionStatus.connecting
                                ? AppColors.amberSoft
                                : AppColors.redSoft,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        wsStatus == WsConnectionStatus.connected
                            ? '● Live WS Aktif'
                            : wsStatus == WsConnectionStatus.connecting
                                ? '● Menghubungkan...'
                                : '○ WS Terputus',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: wsStatus == WsConnectionStatus.connected
                              ? AppColors.emeraldDark
                              : wsStatus == WsConnectionStatus.connecting
                                  ? AppColors.amberText
                                  : AppColors.redText,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  apiBaseUrl,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.slateMuted,
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _showServerUrlDialog,
                  icon: const Icon(Icons.dns_outlined, size: 16),
                  label: const Text('Ubah Alamat Server (LAN / IP)'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        // Ringkasan Header Demo HTTP untuk pengujian RBAC tanpa login
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Header Request HTTP Aktif (Mode Demo)',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    color: AppColors.slateMuted,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'x-demo-user-id: ${headers['x-demo-user-id']}  •  x-demo-role: ${headers['x-demo-role']}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.emeraldDark,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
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
                const SizedBox(height: 4),
                Text(
                  'Tanpa login — ganti peran secara instan untuk mencoba tiap perspektif.',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.slateMuted,
                    fontSize: 12,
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
            icon: const Icon(Icons.swap_horizontal_circle_outlined),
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
            color: AppColors.slateMuted,
            fontSize: 11.5,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}
