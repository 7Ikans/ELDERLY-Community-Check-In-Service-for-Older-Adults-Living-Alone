import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/demo_role.dart';
import '../../core/providers/demo_role_provider.dart';
import '../../core/theme/theme.dart';

class _HistoryEntry {
  const _HistoryEntry({
    required this.day,
    required this.isAlert,
    required this.timeRange,
    required this.title,
    required this.subtitle,
    required this.trailing,
    required this.hasPhoto,
  });

  final int day;
  final bool isAlert;
  final String timeRange;
  final String title;
  final String subtitle;
  final String trailing;
  final bool hasPhoto;
}

class HistoryTab extends ConsumerStatefulWidget {
  const HistoryTab({super.key});

  @override
  ConsumerState<HistoryTab> createState() => _HistoryTabState();
}

class _HistoryTabState extends ConsumerState<HistoryTab> {
  int _selectedDay = 29;
  String _filter = 'all';

  static const _days = <({int day, String label})>[
    (day: 26, label: 'Rab'),
    (day: 27, label: 'Kam'),
    (day: 28, label: 'Jum'),
    (day: 29, label: 'Sab'),
  ];

  static const _entries = <_HistoryEntry>[
    _HistoryEntry(
      day: 29,
      isAlert: true,
      timeRange: '09:41 – 09:50 WIB',
      title: 'Pak Hardjo (Klaster A)',
      subtitle:
          'Kemungkinan jatuh selesai ditangani relawan piket (Lansia Aman).',
      trailing: '',
      hasPhoto: false,
    ),
    _HistoryEntry(
      day: 29,
      isAlert: false,
      timeRange: '08:02 WIB',
      title: 'Ibu Sumarni (No. 12) — 08:02 WIB',
      subtitle: 'Petugas: Mbak Siti Aminah | Sehat & sudah sarapan',
      trailing: 'Lihat Foto →',
      hasPhoto: true,
    ),
    _HistoryEntry(
      day: 29,
      isAlert: false,
      timeRange: '08:20 WIB',
      title: 'Ibu Kartini (No. 4) — 08:20 WIB',
      subtitle: 'Petugas: Pak Joko Susilo | Tanpa foto (istirahat)',
      trailing: 'Catatan →',
      hasPhoto: false,
    ),
    _HistoryEntry(
      day: 28,
      isAlert: false,
      timeRange: '16:40 WIB',
      title: 'Ibu Sumarni (No. 12) — 16:40 WIB',
      subtitle: 'Petugas: Mbak Siti Aminah | Kondisi aman & sudah makan sore',
      trailing: 'Lihat Foto →',
      hasPhoto: true,
    ),
    _HistoryEntry(
      day: 27,
      isAlert: true,
      timeRange: '02:14 – 02:26 WIB',
      title: 'Pak Hardjo (Klaster A)',
      subtitle:
          'SpO₂ di bawah acuan (92%). Relawan mengecek langsung, kondisi stabil.',
      trailing: '',
      hasPhoto: false,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final role = ref.watch(demoRoleProvider)?.role ?? UserRole.adminRt;
    final isVolunteer = role == UserRole.volunteer;

    final pageTitle = isVolunteer
        ? 'Catatan Kunjungan'
        : role == UserRole.family
            ? 'Riwayat Harian'
            : 'Riwayat Wilayah RT';

    final dayEntries = _entries.where((e) => e.day == _selectedDay).toList();
    final filtered = dayEntries.where((e) {
      if (_filter == 'alert') return e.isAlert;
      if (_filter == 'visit') {
        return isVolunteer ? e.hasPhoto : !e.isAlert;
      }
      return true;
    }).toList();

    final alertItems = filtered.where((e) => e.isAlert).toList();
    final visitItems = filtered.where((e) => !e.isAlert).toList();
    final alertCount = dayEntries.where((e) => e.isAlert).length;
    final visitOrPhotoCount = isVolunteer
        ? dayEntries.where((e) => e.hasPhoto).length
        : dayEntries.where((e) => !e.isAlert).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        // Header ala Group-25.png & Group-26.png
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                pageTitle,
                style: textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.4,
                ),
              ),
            ),
            const SizedBox(width: 8),
            if (isVolunteer)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.emeraldSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  '18 Bulan Ini',
                  style: TextStyle(
                    color: AppColors.emeraldDark,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              )
            else
              FilledButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Menyiapkan ekspor PDF/CSV non-diagnostik...',
                      ),
                    ),
                  );
                },
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.navyDark,
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text(
                  'Unduh PDF/CSV',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        // 5-column strip: 4 hari + tile Pilih 30 Hari ala Group-25 & Group-26
        Row(
          children: [
            for (final d in _days) ...[
              Expanded(
                child: InkWell(
                  onTap: () => setState(() => _selectedDay = d.day),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: _selectedDay == d.day
                          ? AppColors.emeraldPrimary
                          : AppColors.cardSurface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _selectedDay == d.day
                            ? AppColors.emeraldPrimary
                            : AppColors.borderSubtle,
                      ),
                    ),
                    child: Column(
                      children: [
                        Text(
                          d.label,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: _selectedDay == d.day
                                ? Colors.white70
                                : AppColors.slateMuted,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          '${d.day}',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: _selectedDay == d.day
                                ? Colors.white
                                : AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 7),
            ],
            Expanded(
              flex: 2,
              child: InkWell(
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Menampilkan rentang 30 hari terakhir.'),
                    ),
                  );
                },
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  decoration: BoxDecoration(
                    color: AppColors.emeraldSoft,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.emeraldPrimary),
                  ),
                  child: const Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.calendar_today_outlined,
                            size: 11,
                            color: AppColors.emeraldDark,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Pilih',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.emeraldDark,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        '30 Hari',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: AppColors.emeraldDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // Filter pills ala Group-25 & Group-26
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            _HistoryFilterChip(
              label: 'Semua (${dayEntries.length})',
              selected: _filter == 'all',
              selectedBg: AppColors.navyDark,
              selectedFg: Colors.white,
              unselectedBorder: AppColors.borderSubtle,
              unselectedBg: AppColors.cardSurface,
              unselectedFg: AppColors.textSecondary,
              onTap: () => setState(() => _filter = 'all'),
            ),
            if (isVolunteer)
              _HistoryFilterChip(
                label: 'Dengan Foto ($visitOrPhotoCount)',
                selected: _filter == 'visit',
                selectedBg: AppColors.emeraldPrimary,
                selectedFg: Colors.white,
                unselectedBorder: AppColors.emeraldBorder,
                unselectedBg: AppColors.emeraldSoft,
                unselectedFg: AppColors.emeraldDark,
                onTap: () => setState(() => _filter = 'visit'),
              )
            else
              _HistoryFilterChip(
                label: 'Darurat ($alertCount)',
                selected: _filter == 'alert',
                selectedBg: AppColors.statusMerah,
                selectedFg: Colors.white,
                unselectedBorder: AppColors.redBorder,
                unselectedBg: AppColors.redSoft,
                unselectedFg: AppColors.redText,
                onTap: () => setState(() => _filter = 'alert'),
              ),
            if (isVolunteer)
              _HistoryFilterChip(
                label: 'Darurat ($alertCount)',
                selected: _filter == 'alert',
                selectedBg: AppColors.statusMerah,
                selectedFg: Colors.white,
                unselectedBorder: AppColors.redBorder,
                unselectedBg: AppColors.redSoft,
                unselectedFg: AppColors.redText,
                onTap: () => setState(() => _filter = 'alert'),
              )
            else
              _HistoryFilterChip(
                label: 'Kunjungan Rutin ($visitOrPhotoCount)',
                selected: _filter == 'visit',
                selectedBg: AppColors.emeraldPrimary,
                selectedFg: Colors.white,
                unselectedBorder: AppColors.borderSubtle,
                unselectedBg: AppColors.cardSurface,
                unselectedFg: AppColors.textSecondary,
                onTap: () => setState(() => _filter = 'visit'),
              ),
          ],
        ),
        const SizedBox(height: 18),
        if (filtered.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 26),
              child: Column(
                children: [
                  const Icon(
                    Icons.event_note_outlined,
                    size: 32,
                    color: AppColors.slateMuted,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Belum ada catatan pada $_selectedDay Nov',
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tidak ada kejadian tercatat untuk filter yang dipilih.',
                    textAlign: TextAlign.center,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.slateMuted,
                    ),
                  ),
                ],
              ),
            ),
          )
        else ...[
          if (alertItems.isNotEmpty) ...[
            Text(
              isVolunteer
                  ? 'MIN, $_selectedDay NOV — SESI PAGI & DARURAT'
                  : 'KELOMPOK 1: KEJADIAN DARURAT ($_selectedDay NOV)',
              style: textTheme.labelSmall?.copyWith(
                color: AppColors.redText,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 8),
            for (final item in alertItems) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.cardSurface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.redBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            item.title,
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          item.timeRange,
                          style: const TextStyle(
                            color: AppColors.emeraldDark,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.subtitle,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
          ],
          if (visitItems.isNotEmpty) ...[
            Text(
              isVolunteer
                  ? 'KUNJUNGAN KLASTER (${visitItems.length} RUMAH)'
                  : 'KELOMPOK 2: KUNJUNGAN RUTIN PAGI',
              style: textTheme.labelSmall?.copyWith(
                color: AppColors.emeraldDark,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 8),
            for (final item in visitItems) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title,
                              style: textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              item.subtitle,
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
                        item.trailing,
                        style: TextStyle(
                          color: item.hasPhoto
                              ? AppColors.emeraldDark
                              : AppColors.slateMuted,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ],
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
                Icons.lock_outline_rounded,
                size: 16,
                color: AppColors.slateMuted,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Foto bukti kunjungan tersimpan terenkripsi dan otomatis terhapus setelah masa retensi.',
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

class _HistoryFilterChip extends StatelessWidget {
  const _HistoryFilterChip({
    required this.label,
    required this.selected,
    required this.selectedBg,
    required this.selectedFg,
    required this.unselectedBorder,
    required this.unselectedBg,
    required this.unselectedFg,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color selectedBg;
  final Color selectedFg;
  final Color unselectedBorder;
  final Color unselectedBg;
  final Color unselectedFg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? selectedBg : unselectedBg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: selected ? selectedBg : unselectedBorder),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? selectedFg : unselectedFg,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
