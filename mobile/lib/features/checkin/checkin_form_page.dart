import 'dart:convert';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import '../../core/network/api_client.dart';
import '../../core/providers/demo_role_provider.dart';
import '../../core/theme/theme.dart';
import '../alerts/alerts_provider.dart';
import '../roster/roster_provider.dart';
import 'live_camera_page.dart';
import 'no_photo_report_page.dart';

class CheckInFormPage extends ConsumerStatefulWidget {
  const CheckInFormPage({
    super.key,
    required this.elderId,
    required this.elderName,
    this.houseLabel,
  });

  final String elderId;
  final String elderName;
  final String? houseLabel;

  @override
  ConsumerState<CheckInFormPage> createState() => _CheckInFormPageState();
}

class _CheckInFormPageState extends ConsumerState<CheckInFormPage> {
  String _status = 'AMAN';
  bool _conscious = true;
  bool _foodMedicine = true;
  bool _noNewComplaint = true;
  final TextEditingController _complaintsController = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _complaintsController.dispose();
    super.dispose();
  }

  int get _checkedPoints {
    var count = 0;
    if (_conscious) count++;
    if (_foodMedicine) count++;
    if (_noNewComplaint) count++;
    return count;
  }

  String get _statusLabel {
    if (_status == 'DARURAT') return 'Merah';
    if (_status == 'BUTUH_PERHATIAN') return 'Kuning';
    return 'Hijau';
  }

  Future<void> _submitCheckIn({
    XFile? capturedPhoto,
    String? noPhotoReason,
    String? extraNotes,
  }) async {
    setState(() => _submitting = true);
    final combinedComplaints = [
      if (_complaintsController.text.trim().isNotEmpty)
        _complaintsController.text.trim(),
      if (extraNotes != null && extraNotes.trim().isNotEmpty)
        extraNotes.trim(),
    ].join(' — ');

    try {
      final apiClient = ref.read(apiClientProvider);
      int statusCode;
      String? errorMessage;

      if (capturedPhoto != null) {
        final uri = Uri.parse(
          '${apiClient.baseUrl}/elders/${widget.elderId}/check-in',
        );
        final request = http.MultipartRequest('POST', uri);
        final headers = apiClient.buildHeaders();
        headers.remove('Content-Type');
        request.headers.addAll(headers);
        request.fields['status'] = _status;
        request.fields['conscious'] = _conscious.toString();
        request.fields['foodMedicine'] = _foodMedicine.toString();
        if (combinedComplaints.isNotEmpty) {
          request.fields['complaints'] = combinedComplaints;
        }
        final bytes = await capturedPhoto.readAsBytes();
        final filename = capturedPhoto.name.isNotEmpty
            ? capturedPhoto.name
            : 'checkin_${DateTime.now().millisecondsSinceEpoch}.jpg';
        request.files.add(
          http.MultipartFile.fromBytes(
            'photo',
            bytes,
            filename: filename,
          ),
        );
        final streamed =
            await request.send().timeout(const Duration(seconds: 12));
        statusCode = streamed.statusCode;
        if (statusCode != 201 && statusCode != 200) {
          final respBody = await streamed.stream.bytesToString();
          try {
            final decoded = jsonDecode(respBody) as Map<String, dynamic>;
            errorMessage = decoded['message'] as String?;
          } catch (_) {}
        }
      } else {
        final response = await apiClient
            .post(
              '/elders/${widget.elderId}/check-in',
              body: {
                'status': _status,
                'conscious': _conscious,
                'foodMedicine': _foodMedicine,
                if (combinedComplaints.isNotEmpty)
                  'complaints': combinedComplaints,
                'noPhotoReason': noPhotoReason,
              },
            )
            .timeout(const Duration(seconds: 6));
        statusCode = response.statusCode;
        if (statusCode != 201 && statusCode != 200) {
          final decoded = jsonDecode(response.body) as Map<String, dynamic>;
          errorMessage = decoded['message'] as String?;
        }
      }

      if (!mounted) return;
      if (statusCode == 201 || statusCode == 200) {
        ref.invalidate(eldersFutureProvider);
        ref.invalidate(rosterDashboardProvider);
        ref.invalidate(alertsFutureProvider);
        Navigator.of(context).pop(true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Check-in kunjungan berhasil dikirim.'),
            backgroundColor: AppColors.emeraldDark,
          ),
        );
      } else {
        setState(() => _submitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              errorMessage ?? 'Gagal mengirim check-in ($statusCode).',
            ),
            backgroundColor: AppColors.statusMerah,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengirim check-in: $e'),
          backgroundColor: AppColors.statusMerah,
        ),
      );
    }
  }

  Future<void> _openLiveCamera() async {
    final result = await Navigator.push<Object?>(
      context,
      MaterialPageRoute(
        builder: (_) => LiveCameraPage(
          elderName: widget.elderName,
          houseLabel: widget.houseLabel,
          checkedPoints: _checkedPoints,
          statusLabel: _statusLabel,
        ),
      ),
    );
    if (!mounted || result == null) return;

    if (result is XFile) {
      await _submitCheckIn(capturedPhoto: result);
    } else if (result is Map) {
      final reason = result['no_photo_reason'] as String?;
      final notes = result['notes'] as String?;
      if (reason != null && reason.isNotEmpty) {
        await _submitCheckIn(noPhotoReason: reason, extraNotes: notes);
      }
    }
  }

  Future<void> _openNoPhotoReasonPicker() async {
    final result = await Navigator.push<Map<String, String>>(
      context,
      MaterialPageRoute(
        builder: (_) => NoPhotoReportPage(
          elderName: widget.elderName,
          initialNotes: _complaintsController.text.trim(),
        ),
      ),
    );

    if (result != null && mounted) {
      final reason = result['reason'];
      final notes = result['notes'];
      if (reason != null && reason.isNotEmpty) {
        await _submitCheckIn(noPhotoReason: reason, extraNotes: notes);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final volunteerName =
        ref.watch(demoRoleProvider)?.displayName ?? 'Relawan Piket';
    final badgeLabel = widget.houseLabel ?? 'Rumah';

    return Scaffold(
      backgroundColor: AppColors.surfaceBackground,
      body: SafeArea(
        child: Column(
          children: [
            // Header ala Group-4.png
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
              child: Row(
                children: [
                  InkWell(
                    onTap: _submitting ? null : () => Navigator.pop(context),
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
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Check-In Harian',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.cardSurface,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: AppColors.borderSubtle),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.lock_outline_rounded,
                          size: 12,
                          color: AppColors.slateMuted,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'DATA MINIM',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: AppColors.slateMuted,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.emeraldSoft,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.emeraldBorder),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          decoration: BoxDecoration(
                            color: AppColors.emeraldPrimary,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Center(
                            child: Text(
                              badgeLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.elderName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Kunjungan oleh $volunteerName',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.emeraldDark,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'OBSERVASI CEPAT (3 POIN WAJIB)',
                    style: TextStyle(
                      color: AppColors.slateMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _ObservationTile(
                    title: 'Lansia Sadar & Responsif',
                    subtitle: 'Menyapa & mengobrol dengan baik',
                    checked: _conscious,
                    onTap: _submitting
                        ? null
                        : () => setState(() => _conscious = !_conscious),
                  ),
                  const SizedBox(height: 8),
                  _ObservationTile(
                    title: 'Makanan, Air & Obat Cukup',
                    subtitle: 'Air minum & sarapan sudah tersedia',
                    checked: _foodMedicine,
                    onTap: _submitting
                        ? null
                        : () => setState(() => _foodMedicine = !_foodMedicine),
                  ),
                  const SizedBox(height: 8),
                  _ObservationTile(
                    title: 'Tanpa Keluhan Fisik Baru',
                    subtitle: 'Gelang terpasang nyaman di pergelangan',
                    checked: _noNewComplaint,
                    onTap: _submitting
                        ? null
                        : () => setState(
                              () => _noNewComplaint = !_noNewComplaint,
                            ),
                  ),
                  const SizedBox(height: 14),
                  // 3-segment status pill ala Group-4.png
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.cardSurface,
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(color: AppColors.borderSubtle),
                    ),
                    child: Row(
                      children: [
                        _StatusSegPill(
                          label: '● Aman',
                          selected: _status == 'AMAN',
                          selectedBg: AppColors.emeraldPrimary,
                          selectedFg: Colors.white,
                          unselectedFg: AppColors.slateMuted,
                          onTap: _submitting
                              ? null
                              : () => setState(() => _status = 'AMAN'),
                        ),
                        _StatusSegPill(
                          label: 'Perhatian',
                          selected: _status == 'BUTUH_PERHATIAN',
                          selectedBg: AppColors.statusKuning,
                          selectedFg: Colors.white,
                          unselectedFg: AppColors.slateMuted,
                          onTap: _submitting
                              ? null
                              : () =>
                                  setState(() => _status = 'BUTUH_PERHATIAN'),
                        ),
                        _StatusSegPill(
                          label: 'Darurat',
                          selected: _status == 'DARURAT',
                          selectedBg: AppColors.statusMerah,
                          selectedFg: Colors.white,
                          unselectedFg: AppColors.redText,
                          onTap: _submitting
                              ? null
                              : () => setState(() => _status = 'DARURAT'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    key: const Key('checkin-complaints-field'),
                    controller: _complaintsController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Keluhan / Catatan Singkat (Opsional)',
                      hintText: 'Contoh: Sudah sarapan dan tampak ceria.',
                    ),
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
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      key: const Key('open-live-camera-button'),
                      onPressed: _submitting ? null : _openLiveCamera,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.emeraldPrimary,
                        minimumSize: const Size(double.infinity, 50),
                      ),
                      icon: const Icon(Icons.camera_alt_outlined, size: 19),
                      label: Text(
                        _submitting
                            ? 'Mengirim...'
                            : 'Lanjut Ambil Foto Bukti →',
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      key: const Key('submit-without-photo-button'),
                      onPressed: _submitting ? null : _openNoPhotoReasonPicker,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 44),
                      ),
                      icon: const Icon(
                        Icons.no_photography_outlined,
                        size: 17,
                      ),
                      label: const Text('Kirim Tanpa Foto (Dengan Alasan)'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ObservationTile extends StatelessWidget {
  const _ObservationTile({
    required this.title,
    required this.subtitle,
    required this.checked,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool checked;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.cardSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: checked ? AppColors.emeraldBorder : AppColors.borderSubtle,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: checked
                      ? AppColors.emeraldPrimary
                      : AppColors.surfaceBackground,
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(
                    color: checked
                        ? AppColors.emeraldPrimary
                        : AppColors.borderStrong,
                  ),
                ),
                child: checked
                    ? const Icon(
                        Icons.check_rounded,
                        color: Colors.white,
                        size: 16,
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.slateMuted,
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

class _StatusSegPill extends StatelessWidget {
  const _StatusSegPill({
    required this.label,
    required this.selected,
    required this.selectedBg,
    required this.selectedFg,
    required this.unselectedFg,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color selectedBg;
  final Color selectedFg;
  final Color unselectedFg;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? selectedBg : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: selected ? selectedFg : unselectedFg,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
