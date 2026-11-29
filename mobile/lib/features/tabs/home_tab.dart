import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/demo_role.dart';
import '../../core/network/api_client.dart';
import '../../core/providers/demo_role_provider.dart';
import '../../core/theme/theme.dart';

class HomeTab extends ConsumerWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(demoRoleProvider);
    final eldersAsync = ref.watch(eldersFutureProvider);
    final textTheme = Theme.of(context).textTheme;

    if (session == null) {
      return const SizedBox.shrink();
    }

    final headerTitle = session.role == UserRole.adminRt
        ? 'Pantauan RT-01'
        : session.role == UserRole.volunteer
            ? 'Pantauan ${session.microCluster ?? "Mikro-Klaster"}'
            : 'Pantauan Keluarga';

    return RefreshIndicator(
      color: AppColors.emeraldPrimary,
      onRefresh: () => ref.refresh(eldersFutureProvider.future),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      headerTitle,
                      style: textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      session.role == UserRole.volunteer
                          ? 'Data Minimization aktif • Riwayat medis disembunyikan'
                          : 'Minggu, 29 Nov | Petugas Aktif: ${session.displayName}',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.emeraldPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              IconButton.outlined(
                tooltip: 'Muat ulang',
                onPressed: () => ref.invalidate(eldersFutureProvider),
                style: IconButton.styleFrom(
                  side: const BorderSide(color: AppColors.borderSubtle),
                  backgroundColor: AppColors.cardSurface,
                ),
                icon: const Icon(
                  Icons.refresh_rounded,
                  color: AppColors.navyDark,
                  size: 20,
                ),
              ),
              if (session.role == UserRole.adminRt ||
                  session.role == UserRole.volunteer) ...[
                const SizedBox(width: 6),
                FilledButton(
                  onPressed: () {
                    ref.read(activeTabIndexProvider.notifier).setIndex(1);
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.emeraldPrimary,
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                  ),
                  child: Text(
                    session.role == UserRole.adminRt ? 'Atur Blok' : 'Cek Piket',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),
          eldersAsync.when(
            data: (elders) {
              final total = elders.length;
              final amanCount = elders
                  .where((e) => e.currentStatusColor == 'HIJAU')
                  .length;
              final waspadaCount = elders
                  .where((e) => e.currentStatusColor == 'KUNING')
                  .length;
              final daruratCount = elders
                  .where((e) => e.currentStatusColor == 'MERAH')
                  .length;
              final perluTindak = waspadaCount + daruratCount;

              // Urutkan prioritas: MERAH -> KUNING -> HIJAU (sesuai desain Pantauan RT)
              final sortedElders = [...elders]..sort((a, b) {
                  int rank(String color) => color == 'MERAH'
                      ? 0
                      : color == 'KUNING'
                          ? 1
                          : 2;
                  return rank(a.currentStatusColor)
                      .compareTo(rank(b.currentStatusColor));
                });

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            total == 0
                                ? 'Belum ada lansia terdaftar pada cakupan peran ini.'
                                : perluTindak == 0
                                    ? '$amanCount dari $total lansia dalam kondisi aman hari ini.'
                                    : '$amanCount dari $total lansia aman — $perluTindak rumah perlu tindak lanjut.',
                            style: textTheme.bodyMedium?.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              _KpiMetric(
                                value: '$total',
                                label: 'Total Lansia',
                                color: AppColors.navyDark,
                              ),
                              _KpiMetric(
                                value: '$amanCount',
                                label: 'Aman / Izin',
                                color: AppColors.emeraldPrimary,
                              ),
                              _KpiMetric(
                                value: '$waspadaCount',
                                label: 'Waspada',
                                color: AppColors.statusKuning,
                              ),
                              _KpiMetric(
                                value: '$daruratCount',
                                label: 'Darurat',
                                color: AppColors.statusMerah,
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          _SegmentedStatusBar(
                            aman: amanCount,
                            waspada: waspadaCount,
                            darurat: daruratCount,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'PRIORITAS TINDAK LANJUT & STATUS RUMAH',
                    style: textTheme.labelSmall?.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (sortedElders.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: Text(
                          'Belum ada data lansia pada cakupan peran ini.',
                        ),
                      ),
                    )
                  else
                    for (final elder in sortedElders) ...[
                      _ElderPriorityCard(
                        elder: elder,
                        showPrivacyNote: session.role == UserRole.volunteer,
                        onActionTap: () {
                          final targetTab =
                              elder.currentStatusColor == 'MERAH' ||
                                      elder.currentStatusColor == 'KUNING'
                                  ? (session.role.hasRosterTab ? 2 : 1)
                                  : (session.role.hasRosterTab ? 1 : 0);
                          ref
                              .read(activeTabIndexProvider.notifier)
                              .setIndex(targetTab);
                        },
                      ),
                      const SizedBox(height: 10),
                    ],
                ],
              );
            },
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: CircularProgressIndicator(
                  color: AppColors.emeraldPrimary,
                ),
              ),
            ),
            error: (err, _) => Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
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
                      'Pastikan backend berjalan di port 3000 agar data lansia dapat dimuat.',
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

class _KpiMetric extends StatelessWidget {
  const _KpiMetric({
    required this.value,
    required this.label,
    required this.color,
  });

  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: textTheme.titleLarge?.copyWith(
              color: color,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: textTheme.labelSmall?.copyWith(
              color: AppColors.textSecondary,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentedStatusBar extends StatelessWidget {
  const _SegmentedStatusBar({
    required this.aman,
    required this.waspada,
    required this.darurat,
  });

  final int aman;
  final int waspada;
  final int darurat;

  @override
  Widget build(BuildContext context) {
    final total = aman + waspada + darurat;
    if (total == 0) {
      return Container(
        height: 6,
        decoration: BoxDecoration(
          color: AppColors.borderSubtle,
          borderRadius: BorderRadius.circular(999),
        ),
      );
    }

    return Row(
      children: [
        if (aman > 0)
          Expanded(
            flex: aman * 10,
            child: Container(
              height: 6,
              decoration: BoxDecoration(
                color: AppColors.statusHijau,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
        if (waspada > 0) ...[
          if (aman > 0) const SizedBox(width: 4),
          Expanded(
            flex: waspada * 10,
            child: Container(
              height: 6,
              decoration: BoxDecoration(
                color: AppColors.statusKuning,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
        ],
        if (darurat > 0) ...[
          if (aman > 0 || waspada > 0) const SizedBox(width: 4),
          Expanded(
            flex: darurat * 10,
            child: Container(
              height: 6,
              decoration: BoxDecoration(
                color: AppColors.statusMerah,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _ElderPriorityCard extends StatelessWidget {
  const _ElderPriorityCard({
    required this.elder,
    required this.showPrivacyNote,
    required this.onActionTap,
  });

  final ElderSummary elder;
  final bool showPrivacyNote;
  final VoidCallback onActionTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isRed = elder.currentStatusColor == 'MERAH';
    final isYellow = elder.currentStatusColor == 'KUNING';

    final cardColor = isRed
        ? AppColors.redSoft
        : isYellow
            ? AppColors.amberSoft
            : AppColors.cardSurface;
    final borderColor = isRed
        ? AppColors.redBorder
        : isYellow
            ? AppColors.amberBorder
            : AppColors.borderSubtle;

    final vitalLine = elder.monitoringMode == 'CONTINGENCY_VISIT_ONLY'
        ? 'Mode Kontingensi (Kunjungan Saja)'
        : [
            if (elder.latestBpm != null) 'BPM ${elder.latestBpm}',
            if (elder.latestSpo2 != null) 'SpO2 ${elder.latestSpo2}%',
            if (elder.latestTemp != null)
              'Suhu ${elder.latestTemp!.toStringAsFixed(1)}°C',
            if (elder.deviceOnline == true)
              'Gelang Online (${elder.deviceBattery ?? 0}%)'
            else
              'Gelang Offline',
          ].join(' • ');

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: isRed || isYellow ? 1.4 : 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: isRed
                      ? AppColors.statusMerah
                      : isYellow
                          ? const Color(0xFFFEF3C7)
                          : AppColors.emeraldSoft,
                  borderRadius: BorderRadius.circular(isRed || isYellow ? 10 : 999),
                ),
                child: Icon(
                  isRed
                      ? Icons.warning_amber_rounded
                      : isYellow
                          ? Icons.priority_high_rounded
                          : Icons.check_rounded,
                  color: isRed
                      ? Colors.white
                      : isYellow
                          ? AppColors.amberText
                          : AppColors.emeraldPrimary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${elder.name} (${elder.age} th)',
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isRed
                          ? 'Indikasi Darurat — Perlu Pengecekan Segera'
                          : isYellow
                              ? 'Indikasi Waspada • $vitalLine'
                              : '${elder.address} • $vitalLine',
                      style: textTheme.bodySmall?.copyWith(
                        color: isRed
                            ? AppColors.redText
                            : isYellow
                                ? AppColors.amberText
                                : AppColors.emeraldDark,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              if (isRed || isYellow) ...[
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: onActionTap,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.navyDark,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    isRed ? 'Tindak →' : 'Cek',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ],
          ),
          if (elder.medicalHistory != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.surfaceBackground,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                elder.medicalHistory!,
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
            ),
          ] else if (showPrivacyNote) ...[
            const SizedBox(height: 8),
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
    );
  }
}
