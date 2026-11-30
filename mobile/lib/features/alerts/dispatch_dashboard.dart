import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/theme.dart';
import 'alerts_provider.dart';
import 'dispatch_provider.dart';
import 'resolve_alert_sheet.dart';

class FamilyDispatchDashboard extends ConsumerStatefulWidget {
  const FamilyDispatchDashboard({
    super.key,
    required this.alert,
  });

  final AlertItem alert;

  @override
  ConsumerState<FamilyDispatchDashboard> createState() =>
      _FamilyDispatchDashboardState();
}

class _FamilyDispatchDashboardState
    extends ConsumerState<FamilyDispatchDashboard> {
  late Timer _timer;
  int _elapsedSeconds = 0;
  bool _muted = false;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _elapsedSeconds =
        DateTime.now().difference(widget.alert.createdAt).inSeconds.clamp(0, 9999);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _elapsedSeconds += 1);
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  String _formatElapsed(int seconds) {
    final mins = (seconds ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  Future<void> _launchAction(String uriString, String fallbackLabel) async {
    try {
      final uri = Uri.parse(uriString);
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Pintas $fallbackLabel: $uriString')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Pintas $fallbackLabel: $uriString')),
        );
      }
    }
  }

  Future<void> _handleSelf(AlertItem alert) async {
    setState(() => _submitting = true);
    try {
      await ref
          .read(alertsRepositoryProvider)
          .claimAlert(alert.id, handledByFamily: true);
      ref.read(dispatchProvider.notifier).updateState(DispatchState.claimed);
      ref.invalidate(alertsFutureProvider);
      ref.invalidate(eldersFutureProvider);
      if (mounted) {
        setState(() {
          _submitting = false;
          _muted = true;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Status diperbarui: Ditangani oleh Keluarga.'),
            backgroundColor: AppColors.emeraldDark,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _submitting = false);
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
    final alertsAsync = ref.watch(alertsFutureProvider);
    final currentAlert = alertsAsync.maybeWhen(
      data: (list) {
        for (final a in list) {
          if (a.id == widget.alert.id) return a;
        }
        return widget.alert;
      },
      orElse: () => widget.alert,
    );

    final state = currentAlert.state == 'RESOLVED'
        ? DispatchState.resolved
        : currentAlert.state == 'CLAIMED'
            ? DispatchState.claimed
            : DispatchState.searching;

    final textTheme = Theme.of(context).textTheme;
    final vitals = currentAlert.vitalSnapshot;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Live Dispatch Darurat'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
        children: [
          _DispatchProgressStepper(state: state),
          const SizedBox(height: 14),
          _buildStateHeaderCard(context, currentAlert, state),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    currentAlert.elder.name,
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${currentAlert.elder.address} • ${currentAlert.elder.microCluster}',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.slateMuted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    currentAlert.title,
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (vitals != null) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        if (vitals['bpm'] != null)
                          _SnapshotChip(label: 'BPM ${vitals['bpm']}'),
                        if (vitals['spo2'] != null)
                          _SnapshotChip(label: 'SpO2 ${vitals['spo2']}%'),
                        if (vitals['temp'] != null)
                          _SnapshotChip(label: 'Suhu ${vitals['temp']}°C'),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (state == DispatchState.searching) ...[
            OutlinedButton.icon(
              key: const Key('mute-alarm-button'),
              onPressed: () => setState(() => _muted = !_muted),
              icon: Icon(
                _muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
              ),
              label: Text(
                _muted
                    ? 'Suara / Getar Diredam (Aktifkan Lagi)'
                    : 'Redam Suara / Getar',
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'PINTAS KONTAK DARURAT',
              style: textTheme.labelSmall?.copyWith(
                color: AppColors.slateMuted,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        _launchAction('tel:081234560001', 'Ketua RT'),
                    icon: const Icon(Icons.call_outlined, size: 16),
                    label: const Text('Ketua RT'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _launchAction(
                      'https://wa.me/6281234560002',
                      'WA Tetangga',
                    ),
                    icon: const Icon(Icons.chat_outlined, size: 16),
                    label: const Text('WA Relawan'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => _launchAction('tel:112', 'Darurat 112'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.statusMerah,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 12,
                      ),
                    ),
                    icon: const Icon(Icons.emergency_outlined, size: 16),
                    label: const Text('112'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              key: const Key('family-handle-self-button'),
              onPressed: _submitting ? null : () => _handleSelf(currentAlert),
              style: FilledButton.styleFrom(backgroundColor: AppColors.navyDark),
              icon: const Icon(Icons.handshake_outlined),
              label: Text(
                _submitting ? 'Memperbarui...' : 'Saya Tangani Sendiri',
              ),
            ),
          ] else if (state == DispatchState.claimed) ...[
            if (currentAlert.claimedBy?.phone != null) ...[
              OutlinedButton.icon(
                onPressed: () => _launchAction(
                  'tel:${currentAlert.claimedBy!.phone}',
                  currentAlert.claimedBy!.name,
                ),
                icon: const Icon(Icons.call_outlined),
                label: Text('Hubungi ${currentAlert.claimedBy!.name}'),
              ),
              const SizedBox(height: 10),
            ],
            FilledButton.icon(
              key: const Key('dispatch-resolve-button'),
              onPressed: () =>
                  showResolveAlertSheet(context, ref, currentAlert),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.emeraldPrimary,
              ),
              icon: const Icon(Icons.check_circle_outline),
              label: const Text('Tutup Kasus (Selesai)'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStateHeaderCard(
    BuildContext context,
    AlertItem alert,
    DispatchState state,
  ) {
    final textTheme = Theme.of(context).textTheme;

    if (state == DispatchState.resolved) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.emeraldSoft,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.emeraldBorder, width: 1.4),
        ),
        child: Column(
          children: [
            Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                color: AppColors.emeraldPrimary.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle_rounded,
                color: AppColors.emeraldPrimary,
                size: 40,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Selesai Ditangani',
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.emeraldDark,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Hasil Kunjungan: ${alert.visitOutcome ?? "AMAN"}',
              style: textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.emeraldDark,
              ),
            ),
            if (alert.resolutionNotes != null) ...[
              const SizedBox(height: 4),
              Text(
                alert.resolutionNotes!,
                textAlign: TextAlign.center,
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ],
        ),
      );
    }

    if (state == DispatchState.claimed) {
      final handlerName = alert.claimedBy?.name ?? 'Relawan Piket';
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.amberSoft,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.amberBorder, width: 1.4),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: AppColors.emeraldSoft,
                  child: const Icon(
                    Icons.person_rounded,
                    color: AppColors.emeraldDark,
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10),
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    color: AppColors.amberText,
                  ),
                ),
                CircleAvatar(
                  radius: 22,
                  backgroundColor: AppColors.navyDark,
                  child: const Icon(
                    Icons.home_rounded,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              alert.handledByFamily
                  ? 'Ditangani Sendiri oleh Keluarga'
                  : 'Ditangani oleh $handlerName — Menuju Lokasi',
              textAlign: TextAlign.center,
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.amberText,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Getaran alarm dihentikan otomatis.',
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.amberText,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.redSoft,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.redBorder, width: 1.4),
      ),
      child: Column(
        children: [
          const SizedBox(
            width: 44,
            height: 44,
            child: CircularProgressIndicator(
              color: AppColors.statusMerah,
              strokeWidth: 3.5,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Mencari Relawan Terdekat...',
            textAlign: TextAlign.center,
            style: textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: AppColors.redText,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: AppColors.redBorder),
            ),
            child: Text(
              'Waktu berjalan: ${_formatElapsed(_elapsedSeconds)} • Eskalasi otomatis 3 menit',
              textAlign: TextAlign.center,
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.redText,
                fontWeight: FontWeight.w700,
                fontSize: 11.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DispatchProgressStepper extends StatelessWidget {
  const _DispatchProgressStepper({required this.state});

  final DispatchState state;

  @override
  Widget build(BuildContext context) {
    final step = state == DispatchState.searching
        ? 0
        : state == DispatchState.claimed
            ? 1
            : 2;

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            _StepNode(
              index: 1,
              label: 'Mencari',
              active: step >= 0,
              current: step == 0,
              color: step == 0 ? AppColors.statusMerah : AppColors.emeraldPrimary,
            ),
            Expanded(
              child: Container(
                height: 2,
                color: step >= 1
                    ? AppColors.emeraldPrimary
                    : AppColors.borderSubtle,
              ),
            ),
            _StepNode(
              index: 2,
              label: 'Menuju',
              active: step >= 1,
              current: step == 1,
              color: step == 1
                  ? AppColors.statusKuning
                  : step > 1
                      ? AppColors.emeraldPrimary
                      : AppColors.slate400,
            ),
            Expanded(
              child: Container(
                height: 2,
                color: step >= 2
                    ? AppColors.emeraldPrimary
                    : AppColors.borderSubtle,
              ),
            ),
            _StepNode(
              index: 3,
              label: 'Selesai',
              active: step >= 2,
              current: step == 2,
              color: step == 2 ? AppColors.emeraldPrimary : AppColors.slate400,
            ),
          ],
        ),
      ),
    );
  }
}

class _StepNode extends StatelessWidget {
  const _StepNode({
    required this.index,
    required this.label,
    required this.active,
    required this.current,
    required this.color,
  });

  final int index;
  final String label;
  final bool active;
  final bool current;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: active ? color : AppColors.surfaceBackground,
            shape: BoxShape.circle,
            border: Border.all(
              color: active ? color : AppColors.borderStrong,
            ),
          ),
          child: Center(
            child: active && !current
                ? const Icon(Icons.check_rounded, size: 14, color: Colors.white)
                : Text(
                    '$index',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: active ? Colors.white : AppColors.slateMuted,
                    ),
                  ),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: current ? FontWeight.w800 : FontWeight.w600,
            color: active ? AppColors.textPrimary : AppColors.slate400,
          ),
        ),
      ],
    );
  }
}

class _SnapshotChip extends StatelessWidget {
  const _SnapshotChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.emeraldSoft,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: AppColors.emeraldDark,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}
