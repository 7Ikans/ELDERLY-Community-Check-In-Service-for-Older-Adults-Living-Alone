import 'package:flutter/material.dart';
import '../../core/theme/theme.dart';

class RosterCheckinTab extends StatelessWidget {
  const RosterCheckinTab({super.key});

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
                  Icons.assignment_turned_in_outlined,
                  color: AppColors.emeraldPrimary,
                  size: 32,
                ),
                const SizedBox(height: 12),
                Text(
                  'Piket & Kunjungan Komunitas',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Tab ini hanya tersedia untuk Ketua RT dan Relawan. Fitur jadwal piket, toggle Unavailable, dan form check-in kamera langsung akan dibangun pada tahap berikutnya.',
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
