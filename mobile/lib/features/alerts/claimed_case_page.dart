import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/theme.dart';
import 'alerts_provider.dart';
import 'resolve_alert_sheet.dart';

class ClaimedCasePage extends ConsumerWidget {
  const ClaimedCasePage({super.key, required this.alert});

  final AlertItem alert;

  Future<void> _launchUri(
    BuildContext context,
    String uriString,
    String label,
  ) async {
    try {
      final uri = Uri.parse(uriString);
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Pintas $label: $uriString')),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Pintas $label: $uriString')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alertsAsync = ref.watch(alertsFutureProvider);
    final currentAlert = alertsAsync.maybeWhen(
      data: (list) {
        for (final a in list) {
          if (a.id == alert.id) return a;
        }
        return alert;
      },
      orElse: () => alert,
    );

    final handler = currentAlert.claimedBy?.name ?? 'Anda';

    return Scaffold(
      backgroundColor: AppColors.surfaceBackground,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
              child: Row(
                children: [
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: AppColors.cardSurface,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.borderSubtle),
                      ),
                      child: const Icon(
                        Icons.chevron_left_rounded,
                        color: AppColors.navyDark,
                        size: 22,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.emeraldSoft,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFF86EFAC)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '✓ SEDANG DITANGANI ($handler)',
                          style: const TextStyle(
                            color: AppColors.emeraldDark,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.4,
                          ),
                        ),
                        const SizedBox(height: 3),
                        const Text(
                          'Keluarga lansia otomatis melihat status kunjungan Anda secara real-time.',
                          style: TextStyle(
                            color: AppColors.emeraldDark,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '${currentAlert.elder.name} — ${currentAlert.elder.address}',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    currentAlert.title,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.redText,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: AppColors.cardSurface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.skyBlueBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'PETUNJUK PENTING PENANGANAN',
                          style: const TextStyle(
                            color: AppColors.skyBlue,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          '1. Pastikan akses pintu rumah (${currentAlert.elder.address}) aman dan periksa kesadaran lansia saat tiba.',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          '2. Bantu lansia duduk/istirahat perlahan bila pusing. Jika membutuhkan penanganan medis darurat, segera hubungi 112.',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _launchUri(
                            context,
                            'tel:081234560001',
                            'Ketua RT / Rumah',
                          ),
                          icon: const Icon(Icons.call_outlined, size: 16),
                          label: const Text('Telepon Rumah'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _launchUri(
                            context,
                            'https://wa.me/6281234560003',
                            'WA Keluarga',
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.emeraldDark,
                          ),
                          icon: const Icon(Icons.chat_outlined, size: 16),
                          label: const Text('WA Keluarga'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              decoration: BoxDecoration(
                color: AppColors.cardSurface,
                border: const Border(
                  top: BorderSide(color: AppColors.borderSubtle),
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.navyDark.withValues(alpha: 0.05),
                    blurRadius: 14,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const Key('claimed-record-result-button'),
                  onPressed: currentAlert.state == 'RESOLVED'
                      ? null
                      : () async {
                          final resolved = await showResolveAlertSheet(
                            context,
                            ref,
                            currentAlert,
                          );
                          if (resolved != null && context.mounted) {
                            Navigator.of(context).pop();
                          }
                        },
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.emeraldPrimary,
                    minimumSize: const Size(double.infinity, 52),
                  ),
                  child: Text(
                    currentAlert.state == 'RESOLVED'
                        ? 'Kasus Sudah Ditutup ✓'
                        : 'Catat Hasil Kunjungan →',
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
