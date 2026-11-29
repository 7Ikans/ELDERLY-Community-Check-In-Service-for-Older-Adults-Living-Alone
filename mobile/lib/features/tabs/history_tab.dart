import 'package:flutter/material.dart';
import '../../core/theme/theme.dart';

class HistoryTab extends StatelessWidget {
  const HistoryTab({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Riwayat Wilayah RT',
              style: textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            FilledButton(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Ekspor PDF/CSV non-diagnostik akan aktif pada Modul Riwayat & Ekspor.',
                    ),
                  ),
                );
              },
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.navyDark,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text(
                'Unduh PDF/CSV',
                style: TextStyle(fontSize: 12),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            _DayPill(day: 'Kam', date: '26', selected: false),
            const SizedBox(width: 8),
            _DayPill(day: 'Jum', date: '27', selected: false),
            const SizedBox(width: 8),
            _DayPill(day: 'Sab', date: '28', selected: false),
            const SizedBox(width: 8),
            _DayPill(day: 'Min', date: '29', selected: true),
            const SizedBox(width: 8),
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.emeraldSoft,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.emeraldBorder),
                ),
                child: Column(
                  children: [
                    Text(
                      'Pilih',
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.emeraldDark,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '30 Hari',
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.emeraldDark,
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
        Wrap(
          spacing: 8,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.navyDark,
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Text(
                'Semua (3)',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.redSoft,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppColors.redBorder),
              ),
              child: const Text(
                'Peringatan (1)',
                style: TextStyle(
                  color: AppColors.redText,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.cardSurface,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: const Text(
                'Kunjungan Rutin (2)',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Text(
          'KELOMPOK 1: PERINGATAN DINI NON-DIAGNOSTIK',
          style: textTheme.labelSmall?.copyWith(
            color: AppColors.redText,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.redSoft,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.redBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Pak Hardjo (Klaster A)',
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    'Hari Ini',
                    style: textTheme.labelSmall?.copyWith(
                      color: AppColors.emeraldPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Indikasi peningkatan detak jantung & penurunan ringan SpO2 (non-diagnostik)',
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'KELOMPOK 2: KUNJUNGAN RUTIN BERKALA',
          style: textTheme.labelSmall?.copyWith(
            color: AppColors.emeraldDark,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 8),
        const _HistoryCheckinTile(
          title: 'Ibu Sumarni (No. 12) — 08:02 WIB',
          subtitle: 'Petugas: Mbak Siti Aminah | Kondisi aman & sudah sarapan',
          trailing: 'Foto Tertutup →',
        ),
        const SizedBox(height: 8),
        const _HistoryCheckinTile(
          title: 'Ibu Kartini (No. 4) — 08:20 WIB',
          subtitle: 'Petugas: Pak Budi Santoso | Tanpa foto (lansia istirahat)',
          trailing: 'Catatan →',
        ),
      ],
    );
  }
}

class _DayPill extends StatelessWidget {
  const _DayPill({
    required this.day,
    required this.date,
    required this.selected,
  });

  final String day;
  final String date;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.emeraldPrimary : AppColors.cardSurface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.emeraldPrimary : AppColors.borderSubtle,
          ),
        ),
        child: Column(
          children: [
            Text(
              day,
              style: textTheme.labelSmall?.copyWith(
                color: selected ? Colors.white70 : AppColors.textSecondary,
              ),
            ),
            Text(
              date,
              style: textTheme.titleSmall?.copyWith(
                color: selected ? Colors.white : AppColors.textPrimary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryCheckinTile extends StatelessWidget {
  const _HistoryCheckinTile({
    required this.title,
    required this.subtitle,
    required this.trailing,
  });

  final String title;
  final String subtitle;
  final String trailing;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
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
              trailing,
              style: textTheme.labelSmall?.copyWith(
                color: AppColors.emeraldDark,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
