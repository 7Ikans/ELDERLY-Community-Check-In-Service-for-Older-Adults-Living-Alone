import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import '../../core/network/api_client.dart';
import '../../core/theme/theme.dart';
import '../alerts/alerts_provider.dart';
import '../roster/roster_provider.dart';
import 'live_camera_page.dart';

class CheckInFormPage extends ConsumerStatefulWidget {
  const CheckInFormPage({
    super.key,
    required this.elderId,
    required this.elderName,
  });

  final String elderId;
  final String elderName;

  @override
  ConsumerState<CheckInFormPage> createState() => _CheckInFormPageState();
}

class _CheckInFormPageState extends ConsumerState<CheckInFormPage> {
  String _status = 'AMAN';
  bool _conscious = true;
  bool _foodMedicine = true;
  final TextEditingController _complaintsController = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _complaintsController.dispose();
    super.dispose();
  }

  Future<void> _submitCheckIn({String? imagePath, String? noPhotoReason}) async {
    setState(() => _submitting = true);
    try {
      final apiClient = ref.read(apiClientProvider);
      int statusCode;
      String? errorMessage;

      if (imagePath != null && imagePath.isNotEmpty) {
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
        if (_complaintsController.text.trim().isNotEmpty) {
          request.fields['complaints'] = _complaintsController.text.trim();
        }
        request.files.add(
          await http.MultipartFile.fromPath('photo', imagePath),
        );
        final streamed =
            await request.send().timeout(const Duration(seconds: 10));
        statusCode = streamed.statusCode;
      } else {
        final response = await apiClient
            .post(
              '/elders/${widget.elderId}/check-in',
              body: {
                'status': _status,
                'conscious': _conscious,
                'foodMedicine': _foodMedicine,
                if (_complaintsController.text.trim().isNotEmpty)
                  'complaints': _complaintsController.text.trim(),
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
        builder: (_) => LiveCameraPage(elderName: widget.elderName),
      ),
    );
    if (!mounted || result == null) return;

    if (result is String) {
      await _submitCheckIn(imagePath: result);
    } else if (result is Map) {
      final reason = result['no_photo_reason'] as String?;
      if (reason != null && reason.isNotEmpty) {
        await _submitCheckIn(noPhotoReason: reason);
      }
    }
  }

  Future<void> _openNoPhotoReasonPicker() async {
    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Kirim Tanpa Foto'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Pilih alasan singkat demi menjaga privasi & kenyamanan lansia:',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 10),
            ListTile(
              key: const Key('reason-resting-option'),
              leading: const Icon(Icons.bedtime_outlined),
              title: const Text('Lansia sedang beristirahat'),
              onTap: () =>
                  Navigator.pop(dialogContext, 'Lansia sedang beristirahat'),
            ),
            ListTile(
              key: const Key('reason-uncomfortable-option'),
              leading: const Icon(Icons.privacy_tip_outlined),
              title: const Text('Tidak nyaman difoto'),
              onTap: () =>
                  Navigator.pop(dialogContext, 'Tidak nyaman difoto'),
            ),
          ],
        ),
      ),
    );

    if (reason != null && mounted) {
      await _submitCheckIn(noPhotoReason: reason);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text('Check-in: ${widget.elderName}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.emeraldSoft,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.emeraldBorder),
            ),
            child: Text(
              'Dokumentasi kunjungan hanya memakai kamera langsung (tanpa akses galeri) atau laporan tanpa foto demi martabat lansia.',
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.emeraldDark,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text(
                    'Sadar & Responsif',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  value: _conscious,
                  onChanged: _submitting
                      ? null
                      : (v) => setState(() => _conscious = v),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text(
                    'Makanan / Obat Teratur',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  value: _foodMedicine,
                  onChanged: _submitting
                      ? null
                      : (v) => setState(() => _foodMedicine = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            key: const Key('checkin-status-dropdown'),
            initialValue: _status,
            decoration: const InputDecoration(labelText: 'Status Kondisi'),
            items: const [
              DropdownMenuItem(value: 'AMAN', child: Text('AMAN')),
              DropdownMenuItem(
                value: 'BUTUH_PERHATIAN',
                child: Text('BUTUH PERHATIAN'),
              ),
              DropdownMenuItem(value: 'DARURAT', child: Text('DARURAT')),
            ],
            onChanged: _submitting
                ? null
                : (v) {
                    if (v != null) setState(() => _status = v);
                  },
          ),
          const SizedBox(height: 14),
          TextField(
            key: const Key('checkin-complaints-field'),
            controller: _complaintsController,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Keluhan / Catatan Singkat',
              hintText: 'Contoh: Sudah sarapan dan tampak ceria.',
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            key: const Key('open-live-camera-button'),
            onPressed: _submitting ? null : _openLiveCamera,
            style: FilledButton.styleFrom(backgroundColor: AppColors.navyDark),
            icon: const Icon(Icons.camera_alt_outlined),
            label: Text(
              _submitting ? 'Mengirim...' : 'Ambil Foto Kamera Langsung',
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            key: const Key('submit-without-photo-button'),
            onPressed: _submitting ? null : _openNoPhotoReasonPicker,
            icon: const Icon(Icons.no_photography_outlined),
            label: const Text('Kirim Tanpa Foto (Dengan Alasan)'),
          ),
        ],
      ),
    );
  }
}
