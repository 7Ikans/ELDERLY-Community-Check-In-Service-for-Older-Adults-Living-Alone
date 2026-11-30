import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/theme.dart';
import 'alerts_provider.dart';
import 'dispatch_provider.dart';

class FullScreenAlarmPage extends ConsumerStatefulWidget {
  const FullScreenAlarmPage({
    super.key,
    required this.alertId,
    required this.elderName,
    required this.address,
    required this.alertType,
    this.vitalSnapshot,
  });

  final String alertId;
  final String elderName;
  final String address;
  final String alertType;
  final Map<String, dynamic>? vitalSnapshot;

  @override
  ConsumerState<FullScreenAlarmPage> createState() =>
      _FullScreenAlarmPageState();
}

class _FullScreenAlarmPageState extends ConsumerState<FullScreenAlarmPage> {
  bool _claiming = false;
  String? _error;
  int _remainingSeconds = 180;
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_remainingSeconds > 0) {
        setState(() => _remainingSeconds--);
      }
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  String _formatCountdown(int seconds) {
    final mins = (seconds ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  Future<void> _claimCase() async {
    setState(() {
      _claiming = true;
      _error = null;
    });

    try {
      await ref.read(alertsRepositoryProvider).claimAlert(widget.alertId);
      ref.read(dispatchProvider.notifier).updateState(DispatchState.claimed);
      ref.invalidate(alertsFutureProvider);
      ref.invalidate(eldersFutureProvider);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kasus diklaim! Status Live Dispatch diperbarui.'),
          backgroundColor: AppColors.emeraldDark,
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _claiming = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final vitals = widget.vitalSnapshot;

    return Scaffold(
      backgroundColor: AppColors.cardSurface,
      body: Container(
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.redBorder, width: 2),
          color: AppColors.cardSurface,
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 12, 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const SizedBox(width: 36),
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.statusMerah,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'ALARM DARURAT — SISA ${_formatCountdown(_remainingSeconds)}',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed:
                          _claiming ? null : () => Navigator.pop(context),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: AppColors.slateMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                  children: [
                    Center(
                      child: Container(
                        width: 108,
                        height: 108,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFFFEE2E2),
                          border: Border.all(
                            color: const Color(0xFFFCA5A5),
                            width: 1.5,
                          ),
                        ),
                        child: Center(
                          child: Container(
                            width: 74,
                            height: 74,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.statusMerah,
                            ),
                            child: const Center(
                              child: Text(
                                '!',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 38,
                                  fontWeight: FontWeight.w900,
                                  height: 1.0,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'PERINGATAN DARURAT!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.redText,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.alertType,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.statusMerah,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${widget.elderName} — ${widget.address}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.cardSurface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: const Color(0xFFFECACA),
                          width: 1.3,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.statusMerah.withValues(alpha: 0.05),
                            blurRadius: 14,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (vitals != null) ...[
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                if (vitals['bpm'] != null)
                                  _AlertVitalChip(
                                    label: '♥ ${vitals['bpm']} bpm',
                                    bgColor: const Color(0xFFFEF3C7),
                                    fgColor: AppColors.amberText,
                                  ),
                                if (vitals['spo2'] != null)
                                  _AlertVitalChip(
                                    label: 'SpO₂ ${vitals['spo2']}%',
                                    bgColor: AppColors.redSoft,
                                    fgColor: AppColors.redText,
                                  ),
                                if (vitals['temp'] != null)
                                  _AlertVitalChip(
                                    label: 'Suhu ${vitals['temp']}°C',
                                    bgColor: AppColors.infoSoft,
                                    fgColor: AppColors.infoText,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 12),
                          ],
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.pin_drop_outlined,
                                size: 17,
                                color: AppColors.slateMuted,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Lokasi: ${widget.address}. Petunjuk penanganan dan kontak keluarga terbuka otomatis saat Anda mengklaim kasus.',
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12.5,
                                    height: 1.45,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(11),
                        decoration: BoxDecoration(
                          color: AppColors.redSoft,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.redBorder),
                        ),
                        child: Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.redText,
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
                decoration: BoxDecoration(
                  color: AppColors.cardSurface,
                  border: const Border(
                    top: BorderSide(color: AppColors.borderSubtle),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.navyDark.withValues(alpha: 0.06),
                      blurRadius: 16,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        key: const Key('fullscreen-claim-button'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.emeraldPrimary,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(double.infinity, 54),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: _claiming ? null : _claimCase,
                        icon: _claiming
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.check_rounded, size: 20),
                        label: const Text(
                          'KLAIM KASUS (SAYA BERANGKAT)',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: TextButton(
                        onPressed:
                            _claiming ? null : () => Navigator.pop(context),
                        style: TextButton.styleFrom(
                          backgroundColor: AppColors.surfaceBackground,
                          foregroundColor: AppColors.textSecondary,
                          minimumSize: const Size(double.infinity, 44),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Tidak Tersedia — Oper ke Cadangan',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AlertVitalChip extends StatelessWidget {
  const _AlertVitalChip({
    required this.label,
    required this.bgColor,
    required this.fgColor,
  });

  final String label;
  final Color bgColor;
  final Color fgColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: fgColor,
          fontWeight: FontWeight.w800,
          fontSize: 12,
        ),
      ),
    );
  }
}
