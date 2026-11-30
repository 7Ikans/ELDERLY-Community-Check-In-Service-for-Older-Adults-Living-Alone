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
      backgroundColor: Colors.red.shade900,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Align(
                alignment: Alignment.topRight,
                child: IconButton(
                  onPressed: _claiming ? null : () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded, color: Colors.white70),
                ),
              ),
              Column(
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    size: 88,
                    color: Colors.white,
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'PERINGATAN DARURAT!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.alertType,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.yellowAccent,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              Card(
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: [
                      Text(
                        widget.elderName,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        widget.address,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 14,
                        ),
                      ),
                      if (vitals != null) ...[
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          alignment: WrapAlignment.center,
                          children: [
                            if (vitals['bpm'] != null)
                              _VitalChip(label: 'BPM ${vitals['bpm']}'),
                            if (vitals['spo2'] != null)
                              _VitalChip(label: 'SpO2 ${vitals['spo2']}%'),
                            if (vitals['temp'] != null)
                              _VitalChip(label: 'Suhu ${vitals['temp']}°C'),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_error != null) ...[
                    Container(
                      padding: const EdgeInsets.all(10),
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: Colors.black38,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.yellowAccent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                  SizedBox(
                    height: 62,
                    child: ElevatedButton(
                      key: const Key('fullscreen-claim-button'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.amber,
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(32),
                        ),
                      ),
                      onPressed: _claiming ? null : _claimCase,
                      child: _claiming
                          ? const CircularProgressIndicator(color: Colors.black)
                          : const Text(
                              'KLAIM KASUS (SAYA BERANGKAT)',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VitalChip extends StatelessWidget {
  const _VitalChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.redSoft,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.redText,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }
}
