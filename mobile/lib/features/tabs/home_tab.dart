import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/demo_role.dart';
import '../../core/network/api_client.dart';
import '../../core/providers/demo_role_provider.dart';
import '../../core/theme/theme.dart';
import '../checkin/checkin_form_page.dart';
import '../elders/device_pairing_screen.dart';
import '../elders/elder_edit_sheet.dart';
import '../elders/elder_registration_wizard.dart';
import '../elders/vital_provider.dart';

class HomeTab extends ConsumerWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(demoRoleProvider);
    final rawEldersAsync = ref.watch(eldersFutureProvider);
    final liveMap = ref.watch(liveTelemetryProvider);
    final eldersAsync = rawEldersAsync.whenData(
      (list) => list.map((e) => e.mergeWithLive(liveMap[e.id])).toList(),
    );
    final textTheme = Theme.of(context).textTheme;

    if (session == null) {
      return const SizedBox.shrink();
    }

    if (session.role == UserRole.volunteer) {
      return RefreshIndicator(
        color: AppColors.emeraldPrimary,
        onRefresh: () => ref.refresh(eldersFutureProvider.future),
        child: _VolunteerHomeBody(
          session: session,
          eldersAsync: eldersAsync,
          onRefreshPressed: () => ref.invalidate(eldersFutureProvider),
          onOpenRoster: () =>
              ref.read(activeTabIndexProvider.notifier).setIndex(1),
          onOpenAlerts: () =>
              ref.read(activeTabIndexProvider.notifier).setIndex(2),
        ),
      );
    }

    final loadedElders = eldersAsync.valueOrNull ?? const <ElderSummary>[];
    final bellCount = loadedElders
        .where(
          (e) =>
              e.currentStatusColor == 'MERAH' ||
              e.currentStatusColor == 'KUNING',
        )
        .length;

    final headerEyebrow = session.role == UserRole.adminRt
        ? 'RT-01 • SRODOL WETAN'
        : 'PEMANTAUAN KELUARGA • 24/7';

    final headerTitle = session.role == UserRole.adminRt
        ? 'Pantauan RT-01'
        : 'Pantauan Keluarga';

    final headerSub = 'Minggu, 29 Nov • Petugas: ${session.displayName}';

    return RefreshIndicator(
      color: AppColors.emeraldPrimary,
      onRefresh: () => ref.refresh(eldersFutureProvider.future),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      headerEyebrow,
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.slateMuted,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.9,
                        fontSize: 10,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      headerTitle,
                      style: textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      headerSub,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.emeraldDark,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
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
                  minimumSize: const Size(40, 40),
                  padding: EdgeInsets.zero,
                  side: const BorderSide(color: AppColors.borderSubtle),
                  backgroundColor: AppColors.cardSurface,
                ),
                icon: const Icon(
                  Icons.refresh_rounded,
                  color: AppColors.navyDark,
                  size: 19,
                ),
              ),
              if (session.role == UserRole.adminRt) ...[
                const SizedBox(width: 6),
                InkWell(
                  onTap: () =>
                      ref.read(activeTabIndexProvider.notifier).setIndex(2),
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    height: 40,
                    padding: const EdgeInsets.symmetric(horizontal: 11),
                    decoration: BoxDecoration(
                      color: AppColors.redSoft,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: AppColors.redBorder),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.notifications_none_rounded,
                          color: AppColors.redText,
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '$bellCount',
                          style: const TextStyle(
                            color: AppColors.redText,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                FilledButton(
                  key: const Key('admin-add-elder-button'),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const ElderRegistrationWizardScreen(),
                      ),
                    );
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.emeraldPrimary,
                    minimumSize: const Size(0, 40),
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                  ),
                  child: const Text(
                    '+ Lansia',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          eldersAsync.when(
            data: (elders) {
              if (session.role == UserRole.family) {
                return _FamilyHomeBody(
                  elders: elders,
                  onOpenAlerts: () =>
                      ref.read(activeTabIndexProvider.notifier).setIndex(1),
                );
              }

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
                  _AdminSummaryCard(
                    total: total,
                    amanCount: amanCount,
                    waspadaCount: waspadaCount,
                    daruratCount: daruratCount,
                    perluTindak: perluTindak,
                  ),
                  if (daruratCount > 0) ...[
                    const SizedBox(height: 10),
                    InkWell(
                      onTap: () => ref
                          .read(activeTabIndexProvider.notifier)
                          .setIndex(2),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          color: AppColors.redSoft,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.redBorder),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.warning_amber_rounded,
                              color: AppColors.redText,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                '$daruratCount indikasi darurat aktif — ketuk untuk melihat tindak lanjut kasus.',
                                style: textTheme.bodySmall?.copyWith(
                                  color: AppColors.redText,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: AppColors.redText,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          session.role == UserRole.volunteer
                              ? 'RUMAH DI MIKRO-KLASTER ANDA'
                              : 'PRIORITAS TINDAK LANJUT & STATUS RUMAH',
                          style: textTheme.labelSmall?.copyWith(
                            color: AppColors.slateMuted,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                      if (session.role == UserRole.adminRt) ...[
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: () => ref
                              .read(activeTabIndexProvider.notifier)
                              .setIndex(1),
                          child: const Text(
                            'Kelola Wilayah ›',
                            style: TextStyle(
                              color: AppColors.emeraldDark,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ],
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
                        isAdminRt: session.role == UserRole.adminRt,
                        isVolunteer: session.role == UserRole.volunteer,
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
                        onQuickCheckIn: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<bool>(
                              builder: (_) => CheckInFormPage(
                                elderId: elder.id,
                                elderName: elder.name,
                              ),
                            ),
                          );
                        },
                        onEditProfile: () =>
                            showEditElderSheet(context, ref, elder),
                        onManageDevice: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => DevicePairingScreen(elder: elder),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 10),
                    ],
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: AppColors.cardSurface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.borderSubtle),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.info_outline_rounded,
                          color: AppColors.slateMuted,
                          size: 17,
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Text(
                            'Status “aman” berarti tidak ada indikasi di luar acuan dan kunjungan berjalan. Ini bukan alat diagnosis medis.',
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.slateMuted,
                              fontSize: 11.5,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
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

class _AdminSummaryCard extends StatelessWidget {
  const _AdminSummaryCard({
    required this.total,
    required this.amanCount,
    required this.waspadaCount,
    required this.daruratCount,
    required this.perluTindak,
  });

  final int total;
  final int amanCount;
  final int waspadaCount;
  final int daruratCount;
  final int perluTindak;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              total == 0
                  ? 'Belum ada lansia terdaftar pada cakupan peran ini.'
                  : perluTindak == 0
                      ? '$amanCount dari $total lansia dalam kondisi aman pagi ini.'
                      : '$amanCount dari $total lansia aman pagi ini — $perluTindak rumah perlu tindak lanjut.',
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                _KpiMetric(
                  value: '$total',
                  label: 'Total Lansia',
                  color: AppColors.navyDark,
                  showDivider: false,
                ),
                _KpiMetric(
                  value: '$amanCount',
                  label: 'Aman / Izin',
                  color: AppColors.emeraldDark,
                ),
                _KpiMetric(
                  value: '$waspadaCount',
                  label: 'Belum Cek',
                  color: AppColors.amberText,
                ),
                _KpiMetric(
                  value: '$daruratCount',
                  label: 'Darurat',
                  color: AppColors.redText,
                ),
              ],
            ),
            const SizedBox(height: 14),
            _SegmentedStatusBar(
              aman: amanCount,
              waspada: waspadaCount,
              darurat: daruratCount,
            ),
          ],
        ),
      ),
    );
  }
}

class _VolunteerHomeBody extends StatefulWidget {
  const _VolunteerHomeBody({
    required this.session,
    required this.eldersAsync,
    required this.onRefreshPressed,
    required this.onOpenRoster,
    required this.onOpenAlerts,
  });

  final DemoSession session;
  final AsyncValue<List<ElderSummary>> eldersAsync;
  final VoidCallback onRefreshPressed;
  final VoidCallback onOpenRoster;
  final VoidCallback onOpenAlerts;

  @override
  State<_VolunteerHomeBody> createState() => _VolunteerHomeBodyState();
}

class _VolunteerHomeBodyState extends State<_VolunteerHomeBody> {
  String? _lastSubmittedElderName;

  Future<void> _openCheckIn(ElderSummary elder) async {
    final result = await Navigator.of(context).push<bool>(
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
    if (result == true && mounted) {
      setState(() => _lastSubmittedElderName = elder.name);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final elders = widget.eldersAsync.valueOrNull ?? const <ElderSummary>[];
    final total = elders.length;
    final amanCount =
        elders.where((e) => e.currentStatusColor == 'HIJAU').length;
    final alertCount = elders
        .where(
          (e) =>
              e.currentStatusColor == 'MERAH' ||
              e.currentStatusColor == 'KUNING',
        )
        .length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        // Header ala Group-9.png & Group-10.png
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Halo, ${widget.session.displayName}',
                    style: textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Minggu, 29 Nov | Utama ${widget.session.microCluster ?? "Klaster A"}',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.emeraldDark,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.emeraldSoft,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppColors.emeraldBorder),
              ),
              child: Text(
                '$amanCount/$total Cek',
                style: const TextStyle(
                  color: AppColors.emeraldDark,
                  fontWeight: FontWeight.w800,
                  fontSize: 11.5,
                ),
              ),
            ),
            const SizedBox(width: 6),
            InkWell(
              onTap: widget.onOpenAlerts,
              borderRadius: BorderRadius.circular(999),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: AppColors.redSoft,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: AppColors.redBorder),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.notifications_none_rounded,
                      size: 15,
                      color: AppColors.redText,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      '$alertCount',
                      style: const TextStyle(
                        color: AppColors.redText,
                        fontWeight: FontWeight.w800,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        widget.eldersAsync.when(
          data: (loaded) {
            final sorted = [...loaded]..sort((a, b) {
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
                if (_lastSubmittedElderName != null) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 13,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.emeraldPrimary,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '✓ Laporan $_lastSubmittedElderName Terkirim!',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13.5,
                                ),
                              ),
                              const SizedBox(height: 2),
                              const Text(
                                'Diterima oleh Ketua RT & Keluarga',
                                style: TextStyle(
                                  color: Color(0xFFD1FAE5),
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          onPressed: () =>
                              setState(() => _lastSubmittedElderName = null),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.navyDark,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(0, 34),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text(
                            'Tutup Info',
                            style: TextStyle(fontSize: 11.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ] else ...[
                  // Bar status Dark Navy "Anda Sedang Aktif Jaga" ala Group-9.png
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.navyDark,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                children: [
                                  Icon(
                                    Icons.circle,
                                    size: 10,
                                    color: Color(0xFF34D399),
                                  ),
                                  SizedBox(width: 7),
                                  Expanded(
                                    child: Text(
                                      'Anda Sedang Aktif Jaga',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              const Text(
                                'Berhalangan? Alihkan tugas ke relawan cadangan',
                                style: TextStyle(
                                  color: Color(0xFF94A3B8),
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: widget.onOpenRoster,
                          style: OutlinedButton.styleFrom(
                            backgroundColor: AppColors.navy800,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(0, 34),
                            side: const BorderSide(color: AppColors.navy700),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text(
                            'Ajukan Izin',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                if (loaded.isNotEmpty) ...[
                  // Strip rute rumah di mikro-klaster
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.emeraldSoft,
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(color: const Color(0xFFA7F3D0)),
                    ),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (var i = 0; i < loaded.length; i++) ...[
                            if (i > 0)
                              const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 10),
                                child: Text(
                                  '—',
                                  style: TextStyle(
                                    color: AppColors.amberText,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            _HouseRouteStop(elder: loaded[i]),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                Text(
                  'SESI PAGI (07.00 - 10.00 WIB) — $amanCount DARI $total SELESAI',
                  style: textTheme.labelSmall?.copyWith(
                    color: AppColors.emeraldDark,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 10),
                if (sorted.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Text(
                        'Belum ada rumah lansia di mikro-klaster ini.',
                      ),
                    ),
                  )
                else
                  for (final elder in sorted) ...[
                    _VolunteerVisitCard(
                      elder: elder,
                      onTapCheckIn: () {
                        if (elder.currentStatusColor == 'MERAH') {
                          widget.onOpenAlerts();
                        } else {
                          _openCheckIn(elder);
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                  ],
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.cardSurface,
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: AppColors.borderSubtle),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.lock_outline_rounded,
                        size: 16,
                        color: AppColors.emeraldDark,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Data Minimization aktif: riwayat medis lansia disembunyikan demi privasi.',
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.slateMuted,
                            fontSize: 11.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 48),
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
                    onPressed: widget.onRefreshPressed,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Coba Muat Ulang'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _HouseRouteStop extends StatelessWidget {
  const _HouseRouteStop({required this.elder});

  final ElderSummary elder;

  @override
  Widget build(BuildContext context) {
    final isRed = elder.currentStatusColor == 'MERAH';
    final isYellow = elder.currentStatusColor == 'KUNING';
    final iconColor = isRed
        ? AppColors.statusMerah
        : isYellow
            ? AppColors.amberText
            : AppColors.emeraldDark;
    final mark = isRed ? '!' : isYellow ? '•' : '✓';
    final houseLabel = elder.houseNumber != '-' ? 'No.${elder.houseNumber}' : elder.name.split(' ').first;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.home_outlined, size: 15, color: iconColor),
        const SizedBox(width: 4),
        Text(
          '$houseLabel $mark',
          style: TextStyle(
            color: iconColor,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _VolunteerVisitCard extends StatelessWidget {
  const _VolunteerVisitCard({
    required this.elder,
    required this.onTapCheckIn,
  });

  final ElderSummary elder;
  final VoidCallback onTapCheckIn;

  @override
  Widget build(BuildContext context) {
    final isRed = elder.currentStatusColor == 'MERAH';
    final isYellow = elder.currentStatusColor == 'KUNING';

    final bgColor = isRed
        ? AppColors.redSoft
        : isYellow
            ? AppColors.cardSurface
            : AppColors.emeraldSoft;
    final borderColor = isRed
        ? AppColors.redBorder
        : isYellow
            ? AppColors.emeraldPrimary
            : const Color(0xFF86EFAC);
    final badgeBg = isRed
        ? const Color(0xFFFEE2E2)
        : isYellow
            ? AppColors.emeraldSoft
            : const Color(0xFFD1FAE5);
    final badgeFg = isRed ? AppColors.redText : AppColors.emeraldDark;
    final subtitleText = isRed
        ? '⚠ Indikasi Darurat — Perlu pengecekan'
        : isYellow
            ? 'Jadwal pagi • Menunggu check-in'
            : '✓ Kondisi sehat • Ketuk untuk check-in';
    final subtitleColor = isRed
        ? AppColors.redText
        : isYellow
            ? AppColors.amberText
            : AppColors.emeraldDark;
    final houseTag = elder.houseNumber != '-'
        ? 'No.${elder.houseNumber}'
        : elder.address.split(' ').first;

    return Material(
      color: bgColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: borderColor, width: isYellow ? 1.4 : 1.2),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTapCheckIn,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: borderColor),
                ),
                child: Center(
                  child: Text(
                    houseTag,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: badgeFg,
                      fontWeight: FontWeight.w800,
                      fontSize: 11.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${elder.name} (${elder.age} th)',
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitleText,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: subtitleColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (isRed)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.statusMerah,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    'Tindak →',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                )
              else if (isYellow)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.emeraldPrimary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    'Kunjungi →',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                )
              else
                const Text(
                  '✓ AMAN',
                  style: TextStyle(
                    color: AppColors.emeraldDark,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FamilyHomeBody extends ConsumerWidget {
  const _FamilyHomeBody({
    required this.elders,
    required this.onOpenAlerts,
  });

  final List<ElderSummary> elders;
  final VoidCallback onOpenAlerts;

  String _formatClock(DateTime dt) {
    final local = dt.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    final ss = local.second.toString().padLeft(2, '0');
    return '$hh:$mm:$ss';
  }

  String _signalQualityLabel(int? sq) {
    switch (sq) {
      case 3:
        return 'Sinyal Baik (3/3)';
      case 2:
        return 'Sinyal Cukup (2/3)';
      case 1:
        return 'Sinyal Lemah (1/3)';
      case 0:
        return 'Tanpa Kontak Kulit';
      default:
        return 'Menunggu Sinyal';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    if (elders.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Text('Belum ada data lansia yang terhubung dengan akun ini.'),
        ),
      );
    }

    final elder = elders.first;
    final vitalLogsAsync = ref.watch(vitalLogsProvider(elder.id));
    final vitalLogs = vitalLogsAsync.valueOrNull ?? const <dynamic>[];

    final isRed = elder.currentStatusColor == 'MERAH';
    final isYellow = elder.currentStatusColor == 'KUNING';
    final bpm = elder.latestBpm ?? 76;
    final spo2 = elder.latestSpo2 ?? 97;
    final temp = elder.latestTemp ?? 34.2;
    final hasDevice = elder.deviceIsPaired && elder.deviceId != null;
    final isOnline =
        elder.deviceStatus == 'ONLINE' || elder.deviceOnline == true;
    final isCharging = elder.deviceCharging == true;
    final isWorn = elder.deviceWorn ?? true;

    final bpmStatus = isCharging
        ? 'Mengisi daya'
        : !isWorn
            ? 'Gelang dilepas'
            : bpm == 0
                ? 'Mengukur...'
                : bpm > 100
                    ? 'Di atas acuan'
                    : bpm < 60
                        ? 'Di bawah acuan'
                        : 'Dalam acuan';

    final spo2Status = isCharging
        ? 'Mengisi daya'
        : !isWorn
            ? 'Gelang dilepas'
            : spo2 == 0
                ? 'Mengukur...'
                : spo2 < 95
                    ? 'Di bawah acuan'
                    : 'Dalam acuan';

    final tempStatus = isCharging
        ? 'Mengisi daya'
        : !isWorn
            ? 'Suhu sekitar'
            : temp > 35.0
                ? 'Di atas acuan'
                : temp < 32.0
                    ? 'Di bawah acuan'
                    : 'Pergelangan';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Hero Pemantauan Keluarga + Smartband 24/7
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF111C33), AppColors.navyDark],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: AppColors.emeraldPrimary.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.watch_rounded,
                      color: Color(0xFF6EE7B7),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${elder.name} (${elder.age} th)',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${elder.address} • ${elder.microCluster}',
                          style: const TextStyle(
                            color: Color(0xFF94A3B8),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isRed
                          ? AppColors.statusMerah.withValues(alpha: 0.22)
                          : isYellow
                              ? AppColors.statusKuning.withValues(alpha: 0.22)
                              : AppColors.statusHijau.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      isRed
                          ? 'DARURAT'
                          : isYellow
                              ? 'WASPADA'
                              : 'AMAN',
                      style: TextStyle(
                        color: isRed
                            ? const Color(0xFFFCA5A5)
                            : isYellow
                                ? const Color(0xFFFDE68A)
                                : const Color(0xFF6EE7B7),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.1),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: hasDevice && isOnline
                            ? AppColors.statusHijau
                            : AppColors.statusKuning,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        hasDevice
                            ? '${elder.deviceId} • ${isOnline ? "Terhubung 24/7 (Online)" : "Gelang Offline"}'
                            : 'Mode Kontingensi (Tanpa Gelang)',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (hasDevice)
                      Text(
                        '${isCharging ? "⚡ " : ""}Baterai ${elder.deviceBattery ?? 85}%',
                        style: const TextStyle(
                          color: Color(0xFF6EE7B7),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                  ],
                ),
              ),
              if (hasDevice) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Text(
                      isCharging
                          ? '⚡ Sedang diisi daya'
                          : isWorn
                              ? '✓ Dipakai • ${_signalQualityLabel(elder.latestSignalQuality)}'
                              : '⚠ Gelang dilepas',
                      style: TextStyle(
                        color: isCharging || isWorn
                            ? const Color(0xFFCBD5E1)
                            : const Color(0xFFFDE68A),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (elder.latestRecordedAt != null)
                      Text(
                        '• Update ${_formatClock(elder.latestRecordedAt!)}',
                        style: const TextStyle(
                          color: Color(0xFF94A3B8),
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
        if (isRed || isYellow) ...[
          const SizedBox(height: 12),
          InkWell(
            onTap: onOpenAlerts,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isRed ? AppColors.redSoft : AppColors.amberSoft,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isRed ? AppColors.redBorder : AppColors.amberBorder,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.notifications_active_rounded,
                    color: isRed ? AppColors.redText : AppColors.amberText,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      isRed
                          ? 'Peringatan darurat aktif! Buka Live Dispatch untuk memantau penanganan.'
                          : 'Terdeteksi indikasi perlu perhatian. Ketuk untuk melihat status.',
                      style: textTheme.bodySmall?.copyWith(
                        color: isRed ? AppColors.redText : AppColors.amberText,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: isRed ? AppColors.redText : AppColors.amberText,
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 14),
        // 3-Column Vital Metric Grid ala Prototype Family
        Row(
          children: [
            Expanded(
              child: _VitalMetricTile(
                icon: Icons.favorite_rounded,
                iconColor: AppColors.statusMerah,
                label: 'Denyut',
                value: '$bpm',
                unit: 'bpm',
                status: bpmStatus,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _VitalMetricTile(
                icon: Icons.water_drop_rounded,
                iconColor: AppColors.skyBlue,
                label: 'SpO₂',
                value: '$spo2',
                unit: '%',
                status: spo2Status,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _VitalMetricTile(
                icon: Icons.thermostat_rounded,
                iconColor: AppColors.emeraldPrimary,
                label: 'Suhu',
                value: temp.toStringAsFixed(1),
                unit: '°C',
                status: tempStatus,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // 24-Jam Tren Denyut (FlChart)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Tren Denyut 24 Jam',
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.emeraldSoft,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'Indikatif',
                        style: TextStyle(
                          color: AppColors.emeraldDark,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Batas acuan atas: 100 bpm • Pembaruan real-time',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.slateMuted,
                    fontSize: 11.5,
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 130,
                  child: _HeartRateTrendChart(
                    latestBpm: bpm,
                    vitalLogs: vitalLogs,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.emeraldSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.verified_user_outlined,
                    color: AppColors.emeraldDark,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Kunjungan & Mode Bersama Keluarga',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Dipantau relawan ${elder.microCluster} dengan bukti foto kamera langsung.',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.slateMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: AppColors.cardSurface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.info_outline_rounded,
                color: AppColors.slateMuted,
                size: 17,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  'Angka sensor adalah indikator komunitas non-diagnostik dan bukan pengganti pemeriksaan dokter.',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.slateMuted,
                    fontSize: 11.5,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _VitalMetricTile extends StatelessWidget {
  const _VitalMetricTile({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.unit,
    required this.status,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final String unit;
  final String status;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 13, color: iconColor),
              const SizedBox(width: 4),
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.slateMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    color: AppColors.navyDark,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                    height: 1.0,
                  ),
                ),
                const SizedBox(width: 2),
                Text(
                  unit,
                  style: const TextStyle(
                    color: AppColors.slateMuted,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            status,
            style: const TextStyle(
              color: AppColors.emeraldDark,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeartRateTrendChart extends StatelessWidget {
  const _HeartRateTrendChart({
    required this.latestBpm,
    this.vitalLogs = const [],
  });

  final int latestBpm;
  final List<dynamic> vitalLogs;

  @override
  Widget build(BuildContext context) {
    final validLogs = vitalLogs
        .whereType<Map<String, dynamic>>()
        .where((log) => ((log['bpm'] as num?)?.toInt() ?? 0) > 0)
        .take(12)
        .toList()
        .reversed
        .toList();

    final List<FlSpot> spots;
    final Map<int, String> bottomLabels = <int, String>{};

    if (validLogs.length >= 2) {
      spots = <FlSpot>[];
      for (var i = 0; i < validLogs.length; i++) {
        final log = validLogs[i];
        final y = ((log['bpm'] as num).toDouble()).clamp(40.0, 160.0);
        spots.add(FlSpot(i.toDouble(), y));

        if (i == 0 || i == validLogs.length ~/ 2 || i == validLogs.length - 1) {
          if (i == validLogs.length - 1) {
            bottomLabels[i] = 'Kini';
          } else {
            final parsed = DateTime.tryParse(log['recordedAt'] as String? ?? '');
            if (parsed != null) {
              final local = parsed.toLocal();
              bottomLabels[i] =
                  '${local.hour.toString().padLeft(2, '0')}.${local.minute.toString().padLeft(2, '0')}';
            }
          }
        }
      }
    } else {
      final base = latestBpm.clamp(58, 118).toDouble();
      spots = <FlSpot>[
        FlSpot(0, (base - 10).clamp(54, 110)),
        FlSpot(1, (base - 8).clamp(54, 110)),
        FlSpot(2, (base - 4).clamp(54, 110)),
        FlSpot(3, (base + 1).clamp(54, 115)),
        FlSpot(4, (base - 2).clamp(54, 115)),
        FlSpot(5, (base + 2).clamp(54, 118)),
        FlSpot(6, base),
      ];
      bottomLabels.addAll(const <int, String>{
        0: '00.00',
        2: '08.00',
        4: '16.00',
        6: 'Kini',
      });
    }

    final lastX = spots.last.x;
    final maxObservedY = spots.fold<double>(
      120,
      (prev, s) => s.y > prev ? s.y + 10 : prev,
    );

    return LineChart(
      LineChartData(
        minY: 45,
        maxY: maxObservedY.clamp(120, 170),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 20,
          getDrawingHorizontalLine: (_) => const FlLine(
            color: AppColors.borderSubtle,
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        extraLinesData: ExtraLinesData(
          horizontalLines: [
            HorizontalLine(
              y: 100,
              color: AppColors.statusKuning,
              strokeWidth: 1.2,
              dashArray: [4, 4],
            ),
          ],
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 22,
              interval: 1,
              getTitlesWidget: (value, meta) {
                final text = bottomLabels[value.toInt()];
                if (text == null) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    text,
                    style: const TextStyle(
                      color: AppColors.slate400,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: AppColors.emeraldPrimary,
            barWidth: 2.5,
            isStrokeCapRound: true,
            dotData: FlDotData(
              show: true,
              checkToShowDot: (spot, _) => spot.x == lastX,
              getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                radius: 4,
                color: Colors.white,
                strokeWidth: 2.5,
                strokeColor: AppColors.emeraldPrimary,
              ),
            ),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.emeraldPrimary.withValues(alpha: 0.2),
                  AppColors.emeraldPrimary.withValues(alpha: 0.0),
                ],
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
    this.showDivider = true,
  });

  final String value;
  final String label;
  final Color color;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Expanded(
      child: Container(
        padding: EdgeInsets.only(left: showDivider ? 10 : 0, right: 4),
        decoration: BoxDecoration(
          border: showDivider
              ? const Border(
                  left: BorderSide(color: AppColors.borderSubtle),
                )
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: textTheme.headlineSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.6,
                height: 1.05,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: textTheme.labelSmall?.copyWith(
                color: AppColors.slateMuted,
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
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
        height: 7,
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
              height: 7,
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
              height: 7,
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
              height: 7,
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
    required this.isAdminRt,
    required this.isVolunteer,
    required this.onActionTap,
    required this.onQuickCheckIn,
    required this.onEditProfile,
    required this.onManageDevice,
  });

  final ElderSummary elder;
  final bool isAdminRt;
  final bool isVolunteer;
  final VoidCallback onActionTap;
  final VoidCallback onQuickCheckIn;
  final VoidCallback onEditProfile;
  final VoidCallback onManageDevice;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isRed = elder.currentStatusColor == 'MERAH';
    final isYellow = elder.currentStatusColor == 'KUNING';

    final leadColor = isRed
        ? AppColors.statusMerah
        : isYellow
            ? AppColors.statusKuning
            : AppColors.statusHijau;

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

    final hasPairedDevice = elder.deviceIsPaired && elder.deviceId != null;
    final isOnline =
        elder.deviceStatus == 'ONLINE' || elder.deviceOnline == true;

    final vitalLine = elder.monitoringMode == 'CONTINGENCY_VISIT_ONLY'
        ? 'Mode Kontingensi (Kunjungan Saja)'
        : [
            if (elder.latestBpm != null) 'BPM ${elder.latestBpm}',
            if (elder.latestSpo2 != null) 'SpO2 ${elder.latestSpo2}%',
            if (elder.latestTemp != null)
              'Suhu ${elder.latestTemp!.toStringAsFixed(1)}°C',
            if (hasPairedDevice)
              (isOnline
                  ? '${elder.deviceId} Online (${elder.deviceBattery ?? 100}%)'
                  : '${elder.deviceId} Offline')
            else
              'Belum Pairing Gelang',
          ].join(' • ');

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: isRed || isYellow ? 1.3 : 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(height: 3, color: leadColor),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: isRed
                            ? AppColors.statusMerah
                            : isYellow
                                ? const Color(0xFFFEF3C7)
                                : AppColors.emeraldSoft,
                        borderRadius: BorderRadius.circular(12),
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
                                : AppColors.emeraldDark,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 11),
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
                          backgroundColor:
                              isRed ? AppColors.statusMerah : AppColors.navyDark,
                          minimumSize: const Size(0, 36),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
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
                if (!isVolunteer) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: hasPairedDevice
                              ? AppColors.emeraldSoft
                              : AppColors.surfaceBackground,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: hasPairedDevice
                                ? AppColors.emeraldBorder
                                : AppColors.borderSubtle,
                          ),
                        ),
                        child: Text(
                          hasPairedDevice
                              ? '${elder.deviceId} • ${isOnline ? "Terpasang (ONLINE)" : "Terpasang (OFFLINE)"}'
                              : 'Belum Pairing Gelang',
                          style: textTheme.labelSmall?.copyWith(
                            color: hasPairedDevice
                                ? AppColors.emeraldDark
                                : AppColors.textSecondary,
                            fontWeight: FontWeight.w700,
                            fontSize: 11,
                          ),
                        ),
                      ),
                      Container(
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
                          elder.microCluster,
                          style: textTheme.labelSmall?.copyWith(
                            color: AppColors.infoText,
                            fontWeight: FontWeight.w700,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                if (elder.medicalHistory != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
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
                ] else if (isVolunteer) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Catatan kesehatan sensitif disembunyikan (Data Minimization).',
                          style: textTheme.labelSmall?.copyWith(
                            color: AppColors.emeraldDark,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: onQuickCheckIn,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 34),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                        ),
                        icon: const Icon(Icons.camera_alt_outlined, size: 14),
                        label: const Text(
                          'Check-In',
                          style: TextStyle(fontSize: 11.5),
                        ),
                      ),
                    ],
                  ),
                ],
                if (isAdminRt) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          key: Key('edit-elder-btn-${elder.id}'),
                          onPressed: onEditProfile,
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 38),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                          ),
                          icon: const Icon(Icons.edit_outlined, size: 15),
                          label: const Text(
                            'Edit Profil',
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          key: Key('pair-elder-btn-${elder.id}'),
                          onPressed: onManageDevice,
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 38),
                            foregroundColor: hasPairedDevice
                                ? AppColors.emeraldDark
                                : AppColors.skyBlue,
                            side: BorderSide(
                              color: hasPairedDevice
                                  ? AppColors.emeraldBorder
                                  : AppColors.skyBlueBorder,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                          ),
                          icon: const Icon(Icons.watch_outlined, size: 15),
                          label: Text(
                            hasPairedDevice ? 'Kelola Gelang' : 'Pairing Gelang',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
