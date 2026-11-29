import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/theme.dart';
import 'roster_models.dart';
import 'roster_provider.dart';

class AdminRosterView extends ConsumerWidget {
  const AdminRosterView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rosterAsync = ref.watch(rosterDashboardProvider);
    final textTheme = Theme.of(context).textTheme;

    return RefreshIndicator(
      color: AppColors.emeraldPrimary,
      onRefresh: () => ref.refresh(rosterDashboardProvider.future),
      child: rosterAsync.when(
        data: (data) {
          final redirectedCount =
              data.rosters.where((r) => r.isRedirected).length;
          final availableVolunteers =
              data.volunteers.where((v) => v.isAvailable).length;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              Text(
                'Pembagian Wilayah RT-01',
                style: textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _SummaryActionCard(
                      key: const Key('summary-volunteers-card'),
                      icon: Icons.groups_outlined,
                      iconColor: AppColors.emeraldDark,
                      backgroundColor: AppColors.emeraldSoft,
                      borderColor: AppColors.emeraldBorder,
                      title: 'Tim Relawan (${data.volunteers.length})',
                      subtitle: '$availableVolunteers siap • Lihat Status →',
                      onTap: () => _showVolunteersSheet(context, ref, data),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _SummaryActionCard(
                      key: const Key('summary-clusters-card'),
                      icon: Icons.home_work_outlined,
                      iconColor: AppColors.skyBlue,
                      backgroundColor: AppColors.skyBlueSoft,
                      borderColor: AppColors.skyBlueBorder,
                      title: 'Blok & Jadwal (${data.rosters.length})',
                      subtitle: redirectedCount > 0
                          ? '$redirectedCount dialihkan • Atur →'
                          : 'Atur Lokasi & Jam →',
                      onTap: () => _showClustersManagerSheet(context, ref, data),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                key: const Key('admin-add-roster-button'),
                onPressed: data.volunteers.length < 2
                    ? null
                    : () => _openEditRosterSheet(
                          context: context,
                          ref: ref,
                          data: data,
                        ),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.navyDark,
                ),
                icon: const Icon(Icons.add_circle_outline_rounded, size: 20),
                label: const Text('Tambah Klaster & Jadwal Piket'),
              ),
              const SizedBox(height: 20),
              Text(
                'DAFTAR BLOK RUMAH & PETUGAS JAGA AKTIF',
                style: textTheme.labelSmall?.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 10),
              if (data.rosters.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Text(
                      'Belum ada jadwal mikro-klaster yang disusun.',
                    ),
                  ),
                )
              else
                for (final roster in data.rosters) ...[
                  _AdminRosterCard(
                    roster: roster,
                    onEdit: () => _openEditRosterSheet(
                      context: context,
                      ref: ref,
                      data: data,
                      existing: roster,
                    ),
                  ),
                  const SizedBox(height: 12),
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
                      'Gagal memuat data roster',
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

  Future<void> _openEditRosterSheet({
    required BuildContext context,
    required WidgetRef ref,
    required RosterDashboardData data,
    DutyRosterItem? existing,
  }) async {
    final savedMessage = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.cardSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return _EditRosterBottomSheet(
          data: data,
          existing: existing,
          onSave: ({
            required String microClusterName,
            required String? areaNote,
            required List<String> elderIds,
            required String scheduleLabel,
            required String visitWindowStart,
            required String visitWindowEnd,
            required String visitDays,
            required String primaryVolunteerId,
            required String backupVolunteerId,
          }) {
            return ref.read(rosterRepositoryProvider).saveRoster(
                  rosterId: existing?.id,
                  microClusterId: existing?.microCluster.id,
                  microClusterName: microClusterName,
                  areaNote: areaNote,
                  elderIds: elderIds,
                  scheduleLabel: scheduleLabel,
                  visitWindowStart: visitWindowStart,
                  visitWindowEnd: visitWindowEnd,
                  visitDays: visitDays,
                  primaryVolunteerId: primaryVolunteerId,
                  backupVolunteerId: backupVolunteerId,
                );
          },
        );
      },
    );

    if (savedMessage != null && context.mounted) {
      ref.invalidate(rosterDashboardProvider);
      ref.invalidate(eldersFutureProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(savedMessage),
          backgroundColor: AppColors.emeraldDark,
        ),
      );
    }
  }

  Future<void> _showVolunteersSheet(
    BuildContext context,
    WidgetRef ref,
    RosterDashboardData data,
  ) {
    final availableCount = data.volunteers.where((v) => v.isAvailable).length;
    final unavailableCount = data.volunteers.length - availableCount;

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.cardSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        final textTheme = Theme.of(sheetContext).textTheme;
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Tim Relawan RT',
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.emeraldSoft,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.emeraldBorder),
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      Text(
                        '✓ $availableCount Siap Piket',
                        style: textTheme.labelMedium?.copyWith(
                          color: AppColors.emeraldDark,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Text(
                        '|',
                        style: TextStyle(color: AppColors.borderSubtle),
                      ),
                      Text(
                        '⏳ $unavailableCount Tidak Tersedia',
                        style: textTheme.labelMedium?.copyWith(
                          color: unavailableCount > 0
                              ? AppColors.amberText
                              : AppColors.emeraldDark,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                for (final v in data.volunteers) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: v.isAvailable
                          ? AppColors.cardSurface
                          : AppColors.amberSoft,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: v.isAvailable
                            ? AppColors.borderSubtle
                            : AppColors.amberBorder,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                v.name,
                                style: textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${v.phone ?? "-"} — ${v.microCluster ?? "Cadangan Lintas Klaster"}',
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
                          v.isAvailable ? '✓ Tersedia' : '⏳ Unavailable',
                          style: textTheme.labelSmall?.copyWith(
                            color: v.isAvailable
                                ? AppColors.emeraldPrimary
                                : AppColors.amberText,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 6),
                FilledButton(
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    _openEditRosterSheet(
                      context: context,
                      ref: ref,
                      data: data,
                    );
                  },
                  child: const Text('Atur Penugasan Relawan →'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showClustersManagerSheet(
    BuildContext context,
    WidgetRef ref,
    RosterDashboardData data,
  ) {
    final firstRoster = data.rosters.isNotEmpty ? data.rosters.first : null;
    final secondRoster = data.rosters.length > 1 ? data.rosters[1] : null;

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.cardSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        final textTheme = Theme.of(sheetContext).textTheme;
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Kelola Klaster & Jadwal RT',
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                // Kartu biru muda terinspirasi mockup Kelola Blok & Jadwal RT
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.skyBlueSoft,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.skyBlueBorder),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Tambah Kelompok Klaster Baru',
                              style: textTheme.labelMedium?.copyWith(
                                color: AppColors.skyBlue,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Maksimal 2–3 rumah lansia per relawan',
                              style: textTheme.bodySmall?.copyWith(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: data.volunteers.length < 2
                            ? null
                            : () {
                                Navigator.of(sheetContext).pop();
                                _openEditRosterSheet(
                                  context: context,
                                  ref: ref,
                                  data: data,
                                );
                              },
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.skyBlue,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                        ),
                        child: const Text('+ Tambah'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'DAFTAR LOKASI KLASTER & RUMAH TERDAFTAR (${data.rosters.length})',
                  style: textTheme.labelSmall?.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 8),
                for (final roster in data.rosters) ...[
                  Card(
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: const BorderSide(color: AppColors.borderSubtle),
                    ),
                    child: ListTile(
                      title: Text(
                        roster.microCluster.areaNote != null &&
                                roster.microCluster.areaNote!.isNotEmpty
                            ? '${roster.microCluster.name} — ${roster.microCluster.areaNote}'
                            : roster.microCluster.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: Text(
                        roster.microCluster.elders.isEmpty
                            ? 'Belum ada rumah terdaftar'
                            : 'Rumah: ${roster.microCluster.elders.map((e) => '${e.name} (No.${e.houseNumber})').join(', ')}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: const Text(
                        'Ubah →',
                        style: TextStyle(
                          color: AppColors.skyBlue,
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                      onTap: () {
                        Navigator.of(sheetContext).pop();
                        _openEditRosterSheet(
                          context: context,
                          ref: ref,
                          data: data,
                          existing: roster,
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                const SizedBox(height: 10),
                Text(
                  'ATURAN JAM KUNJUNGAN RUTIN RT (ACUAN PENGINGAT)',
                  style: textTheme.labelSmall?.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.cardSurface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.borderSubtle),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              firstRoster?.scheduleLabel ?? 'Kunjungan Pagi',
                              style: textTheme.labelSmall?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${firstRoster?.visitWindowStart ?? "07:00"} – ${firstRoster?.visitWindowEnd ?? "10:00"}',
                              style: textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.cardSurface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.borderSubtle),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              secondRoster?.scheduleLabel ?? 'Kunjungan Sore',
                              style: textTheme.labelSmall?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${secondRoster?.visitWindowStart ?? "15:30"} – ${secondRoster?.visitWindowEnd ?? "17:30"}',
                              style: textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: () => Navigator.of(sheetContext).pop(),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.navyDark,
                  ),
                  child: const Text('✓ Selesai Tinjau Klaster & Jadwal'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SummaryActionCard extends StatelessWidget {
  const _SummaryActionCard({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.backgroundColor,
    required this.borderColor,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final Color backgroundColor;
  final Color borderColor;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: backgroundColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: borderColor, width: 1.2),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, color: iconColor, size: 20),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      title,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: iconColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: textTheme.labelSmall?.copyWith(
                  color: iconColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdminRosterCard extends StatelessWidget {
  const _AdminRosterCard({
    required this.roster,
    required this.onEdit,
  });

  final DutyRosterItem roster;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final elders = roster.microCluster.elders;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onEdit,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          roster.microCluster.areaNote != null &&
                                  roster.microCluster.areaNote!.isNotEmpty
                              ? '${roster.microCluster.name} — ${roster.microCluster.areaNote}'
                              : roster.microCluster.name,
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${roster.scheduleLabel} • ${roster.visitWindowStart}–${roster.visitWindowEnd} WIB (${roster.visitDays})',
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.emeraldPrimary,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: roster.isRedirected
                          ? AppColors.amberSoft
                          : AppColors.emeraldSoft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${elders.length}/3 Rumah',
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
              if (roster.isRedirected) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.amberSoft,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.amberBorder),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.swap_horiz_rounded,
                        color: AppColors.amberText,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Dialihkan ke Relawan Cadangan: ${roster.activeVolunteer.name}',
                              style: textTheme.labelMedium?.copyWith(
                                color: AppColors.amberText,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (roster.redirectReason != null) ...[
                              const SizedBox(height: 2),
                              Text(
                                roster.redirectReason!,
                                style: textTheme.bodySmall?.copyWith(
                                  color: AppColors.amberText,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceBackground,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Utama: ${roster.primaryVolunteer.name}',
                            style: textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            'Cadangan: ${roster.backupVolunteer.name}',
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Aktif Sekarang: ${roster.activeVolunteer.name}',
                      style: textTheme.labelSmall?.copyWith(
                        color: roster.isRedirected
                            ? AppColors.amberText
                            : AppColors.emeraldDark,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              if (elders.isEmpty)
                Text(
                  'Belum ada rumah lansia di klaster ini.',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                    fontStyle: FontStyle.italic,
                  ),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final elder in elders)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.borderSubtle),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: elder.currentStatusColor == 'MERAH'
                                    ? AppColors.statusMerah
                                    : elder.currentStatusColor == 'KUNING'
                                        ? AppColors.statusKuning
                                        : AppColors.statusHijau,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${elder.name} (No. ${elder.houseNumber})',
                              style: textTheme.labelSmall?.copyWith(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton.icon(
                  key: Key('edit-roster-${roster.id}'),
                  onPressed: onEdit,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.skyBlue,
                    side: const BorderSide(color: AppColors.skyBlueBorder),
                  ),
                  icon: const Icon(Icons.edit_outlined, size: 17),
                  label: const Text('Ubah Klaster & Jadwal'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

typedef SaveRosterCallback = Future<String> Function({
  required String microClusterName,
  required String? areaNote,
  required List<String> elderIds,
  required String scheduleLabel,
  required String visitWindowStart,
  required String visitWindowEnd,
  required String visitDays,
  required String primaryVolunteerId,
  required String backupVolunteerId,
});

class _EditRosterBottomSheet extends StatefulWidget {
  const _EditRosterBottomSheet({
    required this.data,
    required this.onSave,
    this.existing,
  });

  final RosterDashboardData data;
  final DutyRosterItem? existing;
  final SaveRosterCallback onSave;

  @override
  State<_EditRosterBottomSheet> createState() => _EditRosterBottomSheetState();
}

class _EditRosterBottomSheetState extends State<_EditRosterBottomSheet> {
  late final TextEditingController _clusterNameCtrl;
  late final TextEditingController _areaNoteCtrl;
  late final TextEditingController _scheduleLabelCtrl;
  late final TextEditingController _startCtrl;
  late final TextEditingController _endCtrl;
  late final TextEditingController _daysCtrl;

  late String _primaryId;
  late String _backupId;
  late Set<String> _selectedElderIds;
  bool _saving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _clusterNameCtrl = TextEditingController(
      text: existing?.microCluster.name ?? '',
    );
    _areaNoteCtrl = TextEditingController(
      text: existing?.microCluster.areaNote ?? '',
    );
    _scheduleLabelCtrl = TextEditingController(
      text: existing?.scheduleLabel ?? 'Kunjungan Pagi',
    );
    _startCtrl = TextEditingController(
      text: existing?.visitWindowStart ?? '07:00',
    );
    _endCtrl = TextEditingController(
      text: existing?.visitWindowEnd ?? '10:00',
    );
    _daysCtrl = TextEditingController(
      text: existing?.visitDays ?? 'Setiap Hari',
    );

    final volunteers = widget.data.volunteers;
    _primaryId = existing?.primaryVolunteer.id ?? volunteers.first.id;
    _backupId = existing?.backupVolunteer.id ??
        volunteers.firstWhere((v) => v.id != _primaryId).id;
    _selectedElderIds =
        existing?.microCluster.elders.map((e) => e.id).toSet() ?? <String>{};
  }

  @override
  void dispose() {
    _clusterNameCtrl.dispose();
    _areaNoteCtrl.dispose();
    _scheduleLabelCtrl.dispose();
    _startCtrl.dispose();
    _endCtrl.dispose();
    _daysCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_clusterNameCtrl.text.trim().isEmpty ||
        _scheduleLabelCtrl.text.trim().isEmpty) {
      setState(() {
        _errorMessage = 'Nama mikro-klaster dan nama jadwal wajib diisi.';
      });
      return;
    }

    if (_primaryId == _backupId) {
      setState(() {
        _errorMessage =
            'Relawan Utama dan Relawan Cadangan harus orang yang berbeda.';
      });
      return;
    }

    setState(() {
      _saving = true;
      _errorMessage = null;
    });

    try {
      final msg = await widget.onSave(
        microClusterName: _clusterNameCtrl.text.trim(),
        areaNote: _areaNoteCtrl.text.trim().isEmpty
            ? null
            : _areaNoteCtrl.text.trim(),
        elderIds: _selectedElderIds.toList(),
        scheduleLabel: _scheduleLabelCtrl.text.trim(),
        visitWindowStart: _startCtrl.text.trim(),
        visitWindowEnd: _endCtrl.text.trim(),
        visitDays:
            _daysCtrl.text.trim().isEmpty ? 'Setiap Hari' : _daysCtrl.text.trim(),
        primaryVolunteerId: _primaryId,
        backupVolunteerId: _backupId,
      );
      if (mounted) {
        Navigator.of(context).pop(msg);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _errorMessage = e.toString().replaceFirst('Exception: ', '');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.existing == null
                  ? 'Tambah Klaster & Jadwal Piket'
                  : 'Ubah Klaster & Jadwal Piket',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Atur maksimal 2–3 rumah lansia per relawan dan urutan Relawan Utama → Cadangan.',
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('roster-cluster-name-field'),
              controller: _clusterNameCtrl,
              decoration: const InputDecoration(
                labelText: 'Nama Mikro-Klaster',
                hintText: 'Contoh: Klaster A',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _areaNoteCtrl,
              decoration: const InputDecoration(
                labelText: 'Keterangan Area / Gang',
                hintText: 'Contoh: Gang Melati (No. 12–15)',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('roster-schedule-label-field'),
              controller: _scheduleLabelCtrl,
              decoration: const InputDecoration(
                labelText: 'Nama Jadwal Kunjungan',
                hintText: 'Contoh: Kunjungan Pagi',
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _startCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Jam Mulai',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _endCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Jam Selesai',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _daysCtrl,
              decoration: const InputDecoration(
                labelText: 'Hari Kunjungan',
              ),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              key: const Key('roster-primary-dropdown'),
              initialValue: _primaryId,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Relawan Utama',
              ),
              items: [
                for (final v in widget.data.volunteers)
                  DropdownMenuItem(
                    value: v.id,
                    child: Text(
                      '${v.name} (${v.isAvailable ? "Tersedia" : "Unavailable"})',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (val) {
                if (val != null) setState(() => _primaryId = val);
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: const Key('roster-backup-dropdown'),
              initialValue: _backupId,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Relawan Cadangan',
              ),
              items: [
                for (final v in widget.data.volunteers)
                  DropdownMenuItem(
                    value: v.id,
                    child: Text(
                      '${v.name} (${v.isAvailable ? "Tersedia" : "Unavailable"})',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (val) {
                if (val != null) setState(() => _backupId = val);
              },
            ),
            const SizedBox(height: 16),
            Text(
              'Pilih Rumah Lansia (${_selectedElderIds.length}/3 dipilih)',
              style: textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final elder in widget.data.elders)
                  FilterChip(
                    selected: _selectedElderIds.contains(elder.id),
                    selectedColor: AppColors.emeraldSoft,
                    checkmarkColor: AppColors.emeraldDark,
                    label: Text('${elder.name} (No. ${elder.houseNumber})'),
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          if (_selectedElderIds.length >= 3) {
                            _errorMessage =
                                'Maksimal 3 rumah lansia per mikro-klaster.';
                            return;
                          }
                          _errorMessage = null;
                          _selectedElderIds.add(elder.id);
                        } else {
                          _errorMessage = null;
                          _selectedElderIds.remove(elder.id);
                        }
                      });
                    },
                  ),
              ],
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.redSoft,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.redBorder),
                ),
                child: Text(
                  _errorMessage!,
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.redText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const Key('save-roster-submit-button'),
              onPressed: _saving ? null : _submit,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.navyDark,
              ),
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.check_rounded),
              label: Text(
                _saving ? 'Menyimpan...' : 'Simpan Pengaturan Roster',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
