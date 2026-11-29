import 'package:flutter/material.dart';
import '../../core/theme/theme.dart';

class HistoryTab extends StatelessWidget {
  const HistoryTab({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.history_outlined,
                  color: AppColors.emeraldPrimary,
                  size: 32,
                ),
                const SizedBox(height: 12),
                Text(
                  'Riwayat & Ekspor Laporan',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Riwayat kunjungan berkala, response time kejadian, serta ekspor PDF/CSV non-diagnostik akan tersedia pada tahap berikutnya.',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
