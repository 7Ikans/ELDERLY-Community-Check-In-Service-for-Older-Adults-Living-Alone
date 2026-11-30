import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/theme.dart';
import '../checkin/checkin_form_page.dart';
import 'roster_models.dart';
import 'roster_provider.dart';

class VolunteerRosterView extends ConsumerStatefulWidget {
  const VolunteerRosterView({super.key});

  @override
  ConsumerState<VolunteerRosterView> createState() =>
      _VolunteerRosterViewState();
}

class _VolunteerRosterViewState extends ConsumerState<VolunteerRosterView> {
  bool _updatingAvailability = false;
  String? _statusFeedbackBanner;

  static const _weekDays = <({String label, bool hasDot, bool isToday})>[
    (label: 'Sen', hasDot: false, isToday: false),
    (label: 'Sel', hasDot: true, isToday: false),
    (label: 'Rab', hasDot: false, isToday: false),
    (label: 'Kam', hasDot: true, isToday: false),
    (label: 'Jum', hasDot: false, isToday: false),
    (label: 'Sab', hasDot: false, isToday: false),
    (label: 'Min', hasDot: true, isToday: true),
  ];

  Future<void> _onToggleUnavailable(
    BuildContext context,
    bool markUnavailable,
  ) async {
    String? reason;

    if (markUnavailable) {
      final reasonCtrl = TextEditingController();
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Alihkan ke Relawan Cadangan?'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Jika Anda menandai Tidak Tersedia, jadwal kunjungan berkala dan piket darurat aktif akan langsung dialihkan ke Relawan Cadangan.',
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: reasonCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Alasan singkat (opsional)',
                    hintText: 'Contoh: Ada urusan keluarga mendadak',
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Batal'),
              ),
              FilledButton(
                key: const Key('confirm-unavailable-button'),
                onPressed: () => Navigator.of(dialogContext).pop(true),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.navyDark,
                ),
                child: const Text('Ya, Alihkan'),
              ),
            ],
          );
        },
      );
      reason = reasonCtrl.text.trim();
      reasonCtrl.dispose();

      if (confirmed != true) return;
    }

    setState(() => _updatingAvailability = true);

    try {
      final result = await ref
          .read(rosterRepositoryProvider)
          .updateAvailability(isAvailable: !markUnavailable, reason: reason);

      if (!mounted) return;
      setState(() {
        _updatingAvailability = false;
        _statusFeedbackBanner = result.message;
      });
      ref.invalidate(rosterDashboardProvider);
      ref.invalidate(eldersFutureProvider);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result.message),
            backgroundColor: markUnavailable
                ? AppColors.amberText
                : AppColors.emeraldDark,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _updatingAvailability = false);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            backgroundColor: AppColors.statusMerah,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final rosterAsync = ref.watch(rosterDashboardProvider);
    final textTheme = Theme.of(context).textTheme;

    return RefreshIndicator(
      color: AppColors.emeraldPrimary,
      onRefresh: () => ref.refresh(rosterDashboardProvider.future),
      child: rosterAsync.when(
        data: (data) {
          final currentUser = data.currentUser;
          final isAvailable = currentUser?.isAvailable ?? true;
          final isUnavailable = !isAvailable;

          final seenElderIds = <String>{};
          final clusterElders = <RosterElderItem>[];
          for (final roster in data.rosters) {
            for (final elder in roster.microCluster.elders) {
              if (seenElderIds.add(elder.id)) {
                clusterElders.add(elder);
              }
            }
          }

          final backupName = data.rosters.isNotEmpty
              ? data.rosters.first.backupVolunteer.name
              : 'Relawan Cadangan';
          final clusterTitle = data.rosters.isNotEmpty
              ? data.rosters.first.microCluster.name
              : (currentUser?.microCluster ?? 'Mikro-Klaster');

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              Text(
                'Jadwal Jaga $clusterTitle',
                style: textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 12),
              // Strip jadwal mingguan ala Group-20.png
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.cardSurface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Row(
                  children: [
                    for (final day in _weekDays)
                      Expanded(
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: day.isToday
                                  ? AppColors.navyDark
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  day.label,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: day.isToday || day.hasDot
                                        ? FontWeight.w800
                                        : FontWeight.w500,
                                    color: day.isToday
                                        ? Colors.white
                                        : day.hasDot
                                            ? AppColors.emeraldDark
                                            : AppColors.slateMuted,
                                  ),
                                ),
                                if (day.hasDot) ...[
                                  const SizedBox(width: 2),
                                  Container(
                                    width: 5,
                                    height: 5,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: day.isToday
                                          ? const Color(0xFF34D399)
                                          : AppColors.emeraldPrimary,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              // Kartu status piket & toggle Tidak Tersedia
              Card(
                color: isUnavailable
                    ? AppColors.amberSoft
                    : AppColors.emeraldSoft,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: BorderSide(
                    color: isUnavailable
                        ? AppColors.amberBorder
                        : AppColors.emeraldBorder,
                    width: 1.3,
                  ),
                ),
                child: Column(
                  children: [
                    SwitchListTile(
                      key: const Key('volunteer-unavailable-switch'),
                      value: isUnavailable,
                      activeThumbColor: const Color(0xFFD97706),
                      title: const Text(
                        'Status Tidak Tersedia (Unavailable)',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      subtitle: Text(
                        isUnavailable
                            ? 'Jadwal kunjungan & piket darurat Anda sedang dialihkan otomatis ke Relawan Cadangan.'
                            : 'Anda sedang aktif bertugas. Aktifkan toggle ini jika berhalangan hadir.',
                        style: textTheme.bodySmall?.copyWith(
                          color: isUnavailable
                              ? AppColors.amberText
                              : AppColors.emeraldDark,
                        ),
                      ),
                      onChanged: _updatingAvailability
                          ? null
                          : (val) => _onToggleUnavailable(context, val),
                    ),
                    if (_updatingAvailability)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 12),
                        child: LinearProgressIndicator(
                          color: AppColors.emeraldPrimary,
                        ),
                      ),
                  ],
                ),
              ),
              if (_statusFeedbackBanner != null ||
                  data.rosters.any((r) => r.isRedirected)) ...[
                const SizedBox(height: 10),
                Container(
                  key: const Key('volunteer-redirect-confirmation-banner'),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.amberSoft,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.amberBorder),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.swap_horiz_rounded,
                        color: AppColors.amberText,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _statusFeedbackBanner ??
                              'Pengalihan aktif: Jadwal kunjungan & piket darurat telah dialihkan ke Relawan Cadangan.',
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.amberText,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Text(
                'JADWAL KUNJUNGAN HARI INI',
                style: textTheme.labelSmall?.copyWith(
                  color: AppColors.slateMuted,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 8),
              if (data.rosters.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Belum ada jadwal piket untuk Anda hari ini.'),
                  ),
                )
              else
                for (var idx = 0; idx < data.rosters.length; idx++) ...[
                  Builder(
                    builder: (context) {
                      final roster = data.rosters[idx];
                      final isPrimaryToday = idx == 0 && !roster.isRedirected;

                      return Container(
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(
                          color: isPrimaryToday
                              ? AppColors.emeraldSoft
                              : AppColors.cardSurface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: roster.isRedirected
                                ? AppColors.amberBorder
                                : isPrimaryToday
                                    ? AppColors.emeraldPrimary
                                    : AppColors.borderSubtle,
                            width: isPrimaryToday ? 1.4 : 1,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${roster.microCluster.name} • ${roster.scheduleLabel}',
                                    style: textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      color: isPrimaryToday
                                          ? AppColors.emeraldDark
                                          : AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: roster.isRedirected
                                        ? const Color(0xFFFEF3C7)
                                        : Colors.white,
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: roster.isRedirected
                                          ? AppColors.amberBorder
                                          : AppColors.emeraldBorder,
                                    ),
                                  ),
                                  child: Text(
                                    roster.isRedirected
                                        ? 'Dialihkan ke Cadangan'
                                        : 'Piket Aktif',
                                    style: textTheme.labelSmall?.copyWith(
                                      color: roster.isRedirected
                                          ? AppColors.amberText
                                          : AppColors.emeraldDark,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Jam Kunjungan: ${roster.visitWindowStart}–${roster.visitWindowEnd} WIB (${roster.visitDays})',
                              style: textTheme.bodySmall?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(11),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.85),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: AppColors.borderSubtle,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Penanggung Jawab Aktif: ${roster.activeVolunteer.name}',
                                    style: textTheme.bodySmall?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      color: roster.isRedirected
                                          ? AppColors.amberText
                                          : AppColors.emeraldDark,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Pendamping Cadangan: ${roster.backupVolunteer.name}',
                                    style: textTheme.bodySmall?.copyWith(
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                ],
              if (isUnavailable) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.cardSurface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AppColors.amberBorder,
                      width: 1.4,
                    ),
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.amberSoft,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          '⏸ IZIN BERHALANGAN AKTIF',
                          style: TextStyle(
                            color: AppColors.amberText,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Tugas Jaga Dialihkan Sementara ke $backupName',
                        textAlign: TextAlign.center,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _updatingAvailability
                              ? null
                              : () => _onToggleUnavailable(context, false),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.emeraldPrimary,
                          ),
                          icon: const Icon(Icons.check_rounded, size: 18),
                          label: const Text('Aktif Jaga Kembali Sekarang'),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'RUMAH LANSIA DI MIKRO-KLASTER (${clusterElders.length})',
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.slateMuted,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                  if (data.dataMinimizationActive) ...[
                    const SizedBox(width: 8),
                    Text(
                      'Privasi Data Aktif',
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.emeraldPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              for (final elder in clusterElders) ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      children: [
                        ListTile(
                          leading: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: elder.currentStatusColor == 'MERAH'
                                  ? AppColors.redSoft
                                  : elder.currentStatusColor == 'KUNING'
                                      ? AppColors.amberSoft
                                      : AppColors.emeraldSoft,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.home_outlined,
                              color: elder.currentStatusColor == 'MERAH'
                                  ? AppColors.statusMerah
                                  : elder.currentStatusColor == 'KUNING'
                                      ? AppColors.amberText
                                      : AppColors.emeraldPrimary,
                            ),
                          ),
                          title: Text(
                            '${elder.name} (${elder.age} th)',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          subtitle: Text(
                            '${elder.address} • ${elder.microCluster}\n'
                            'Catatan medis detail disembunyikan (Data Minimization)',
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          isThreeLine: true,
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.infoSoft,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppColors.infoBorder),
                            ),
                            child: Text(
                              'No. ${elder.houseNumber}',
                              style: textTheme.labelSmall?.copyWith(
                                color: AppColors.infoText,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              key: Key('checkin-elder-btn-${elder.id}'),
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<bool>(
                                    builder: (_) => CheckInFormPage(
                                      elderId: elder.id,
                                      elderName: elder.name,
                                      houseLabel: elder.houseNumber != '-'
                                          ? 'No. ${elder.houseNumber}'
                                          : elder.address,
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(
                                Icons.camera_alt_outlined,
                                size: 18,
                              ),
                              label: const Text('Check-In Kunjungan'),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ],
          );
        },
        loading: () => const Center(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: CircularProgressIndicator(color: AppColors.emeraldPrimary),
          ),
        ),
        error: (err, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Gagal memuat jadwal relawan',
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
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () => ref.invalidate(rosterDashboardProvider),
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Coba Muat Ulang'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
