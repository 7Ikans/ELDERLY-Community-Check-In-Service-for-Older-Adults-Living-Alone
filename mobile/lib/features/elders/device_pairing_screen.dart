import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/theme.dart';
import '../roster/roster_provider.dart';
import 'elder_repository.dart';
import 'qr_scanner_page.dart';

class DevicePairingScreen extends ConsumerStatefulWidget {
  const DevicePairingScreen({
    super.key,
    required this.elder,
  });

  final ElderSummary elder;

  @override
  ConsumerState<DevicePairingScreen> createState() =>
      _DevicePairingScreenState();
}

class _DevicePairingScreenState extends ConsumerState<DevicePairingScreen> {
  late bool _isPaired;
  String? _pairedDeviceId;
  String? _deviceStatus;
  int? _battery;

  @override
  void initState() {
    super.initState();
    _isPaired = widget.elder.deviceIsPaired && widget.elder.deviceId != null;
    _pairedDeviceId = widget.elder.deviceId;
    _deviceStatus = widget.elder.deviceStatus ??
        (widget.elder.deviceOnline == true ? 'ONLINE' : 'OFFLINE');
    _battery = widget.elder.deviceBattery;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Pairing Gelang — ${widget.elder.name}'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: DevicePairingBody(
            elderId: widget.elder.id,
            elderName: widget.elder.name,
            isPaired: _isPaired,
            pairedDeviceId: _pairedDeviceId,
            deviceStatus: _deviceStatus,
            battery: _battery,
            onPairedSuccess: (deviceId, message) {
              setState(() {
                _isPaired = true;
                _pairedDeviceId = deviceId;
                _deviceStatus = 'ONLINE';
                _battery ??= 100;
              });
              ref.invalidate(eldersFutureProvider);
              ref.invalidate(rosterDashboardProvider);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(message),
                  backgroundColor: AppColors.emeraldDark,
                ),
              );
            },
            onUnpairedSuccess: (message) {
              setState(() {
                _isPaired = false;
                _pairedDeviceId = null;
                _deviceStatus = 'OFFLINE';
              });
              ref.invalidate(eldersFutureProvider);
              ref.invalidate(rosterDashboardProvider);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(message),
                  backgroundColor: AppColors.emeraldDark,
                ),
              );
            },
            onContingencySelected: () async {
              await ref.read(elderRepositoryProvider).updateElder(
                    elderId: widget.elder.id,
                    name: widget.elder.name,
                    age: widget.elder.age,
                    address: widget.elder.address,
                    houseNumber: widget.elder.houseNumber,
                    medicalHistory: widget.elder.medicalHistory,
                    notes: widget.elder.notes,
                    microClusterId: widget.elder.microClusterId,
                    microCluster: widget.elder.microCluster,
                    monitoringMode: 'CONTINGENCY_VISIT_ONLY',
                  );
              ref.invalidate(eldersFutureProvider);
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Mode Kontingensi (Kunjungan Saja) diaktifkan tanpa gelang.',
                  ),
                ),
              );
              Navigator.of(context).pop();
            },
          ),
        ),
      ),
    );
  }
}

class DevicePairingBody extends ConsumerStatefulWidget {
  const DevicePairingBody({
    super.key,
    required this.elderId,
    required this.elderName,
    required this.isPaired,
    required this.onPairedSuccess,
    this.pairedDeviceId,
    this.deviceStatus,
    this.battery,
    this.onUnpairedSuccess,
    this.onContingencySelected,
    this.initialDeviceId,
  });

  final String elderId;
  final String elderName;
  final bool isPaired;
  final String? pairedDeviceId;
  final String? deviceStatus;
  final int? battery;
  final String? initialDeviceId;
  final void Function(String deviceId, String message) onPairedSuccess;
  final void Function(String message)? onUnpairedSuccess;
  final Future<void> Function()? onContingencySelected;

  @override
  ConsumerState<DevicePairingBody> createState() => _DevicePairingBodyState();
}

class _DevicePairingBodyState extends ConsumerState<DevicePairingBody> {
  late final TextEditingController _deviceIdCtrl;
  bool _submitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _deviceIdCtrl = TextEditingController(text: widget.initialDeviceId ?? '');
  }

  @override
  void dispose() {
    _deviceIdCtrl.dispose();
    super.dispose();
  }

  Future<void> _openScanner() async {
    final scanned = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const QrScannerPage()),
    );
    if (scanned != null && scanned.trim().isNotEmpty && mounted) {
      setState(() {
        _deviceIdCtrl.text = scanned.trim().toUpperCase();
        _errorMessage = null;
      });
    }
  }

  Future<void> _submitPair() async {
    final code = _deviceIdCtrl.text.trim().toUpperCase();
    if (code.isEmpty) {
      setState(() {
        _errorMessage = 'Masukkan kode Device ID gelang (misal: BAND-001).';
      });
      return;
    }

    setState(() {
      _submitting = true;
      _errorMessage = null;
    });

    try {
      final message = await ref.read(elderRepositoryProvider).pairDevice(
            elderId: widget.elderId,
            deviceId: code,
          );
      if (!mounted) return;
      setState(() => _submitting = false);
      widget.onPairedSuccess(code, message);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _confirmAndUnpair() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Lepas Pairing Gelang?'),
        content: Text(
          'Gelang ${widget.pairedDeviceId} akan dilepas dari profil ${widget.elderName} agar dapat dipakai ulang pada lansia lain. Jadwal kunjungan relawan tetap aktif.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const Key('confirm-unpair-device-button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.statusMerah,
            ),
            child: const Text('Ya, Lepas Pairing'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() {
      _submitting = true;
      _errorMessage = null;
    });

    try {
      final message = await ref
          .read(elderRepositoryProvider)
          .unpairDevice(elderId: widget.elderId);
      if (!mounted) return;
      setState(() => _submitting = false);
      widget.onUnpairedSuccess?.call(message);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    if (widget.isPaired && widget.pairedDeviceId != null) {
      final isOnline = widget.deviceStatus == 'ONLINE';
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.emeraldSoft,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.emeraldBorder, width: 1.4),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.emeraldPrimary,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.watch_outlined,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.pairedDeviceId!,
                            style: textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            'Terpasang pada ${widget.elderName} • 1 Gelang = 1 Lansia',
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.emeraldDark,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        isOnline ? '● ONLINE' : '○ OFFLINE',
                        style: textTheme.labelSmall?.copyWith(
                          color: isOnline
                              ? AppColors.emeraldPrimary
                              : AppColors.amberText,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (widget.battery != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'Baterai ${widget.battery}%',
                          style: textTheme.labelSmall?.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 12),
            _ErrorNoticeBox(message: _errorMessage!),
          ],
          const SizedBox(height: 20),
          Container(
            decoration: BoxDecoration(
              color: AppColors.redSoft,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.redBorder),
            ),
            child: TextButton.icon(
              key: const Key('unpair-device-button'),
              onPressed: _submitting ? null : _confirmAndUnpair,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.redText,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              icon: const Icon(Icons.link_off_rounded),
              label: Text(
                _submitting
                    ? 'Melepas Pairing...'
                    : 'Lepas Pairing (Unpair)',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.emeraldSoft,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: AppColors.emeraldBorder),
            ),
            child: Text(
              '● SYARAT WAJIB AKTIVASI 24/7 (1 GELANG = 1 LANSIA)',
              style: textTheme.labelSmall?.copyWith(
                color: AppColors.emeraldDark,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'Pairing Gelang Wajib',
          textAlign: TextAlign.center,
          style: textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 16),
        // Kartu Navy QR Scanner (Group-2.png)
        Material(
          color: AppColors.navyDark,
          borderRadius: BorderRadius.circular(20),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: const Key('open-qr-scanner-button'),
            onTap: _submitting ? null : _openScanner,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
              child: Column(
                children: [
                  Container(
                    width: 112,
                    height: 112,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: AppColors.statusHijau,
                        width: 2.2,
                      ),
                    ),
                    child: const Icon(
                      Icons.qr_code_scanner_rounded,
                      color: Colors.white,
                      size: 56,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Ketuk untuk Scan QR pada Bodi Gelang',
                    style: textTheme.bodyMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Atau masukkan Device ID manual di bawah untuk uji cepat',
                    style: textTheme.bodySmall?.copyWith(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ATAU KODE DEVICE ID MANUAL',
                  style: textTheme.labelSmall?.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: const Key('manual-device-id-field'),
                        controller: _deviceIdCtrl,
                        textCapitalization: TextCapitalization.characters,
                        decoration: const InputDecoration(
                          hintText: 'Contoh: BAND-001',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    FilledButton(
                      key: const Key('pair-device-submit-button'),
                      onPressed: _submitting ? null : _submitPair,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.navyDark,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 16,
                        ),
                      ),
                      child: _submitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Pasang'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (_errorMessage != null) ...[
          const SizedBox(height: 12),
          _ErrorNoticeBox(message: _errorMessage!),
        ],
        if (widget.onContingencySelected != null) ...[
          const SizedBox(height: 18),
          OutlinedButton(
            key: const Key('contingency-mode-button'),
            onPressed: _submitting
                ? null
                : () async {
                    setState(() => _submitting = true);
                    try {
                      await widget.onContingencySelected!.call();
                    } finally {
                      if (mounted) setState(() => _submitting = false);
                    }
                  },
            child: const Text('Mode Kontingensi (Alat/WiFi Menyusul) →'),
          ),
        ],
      ],
    );
  }
}

class _ErrorNoticeBox extends StatelessWidget {
  const _ErrorNoticeBox({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.redSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.redBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: AppColors.redText,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.redText,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
