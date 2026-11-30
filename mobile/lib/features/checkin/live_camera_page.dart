import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import '../../core/theme/theme.dart';
import 'no_photo_report_page.dart';

class LiveCameraPage extends StatefulWidget {
  const LiveCameraPage({
    super.key,
    required this.elderName,
    this.houseLabel,
    this.checkedPoints = 3,
    this.statusLabel = 'Hijau',
  });

  final String elderName;
  final String? houseLabel;
  final int checkedPoints;
  final String statusLabel;

  @override
  State<LiveCameraPage> createState() => _LiveCameraPageState();
}

class _LiveCameraPageState extends State<LiveCameraPage> {
  CameraController? _controller;
  List<CameraDescription>? _cameras;
  bool _isInitialized = false;
  bool _cameraUnavailable = false;
  bool _capturing = false;

  XFile? _capturedFile;
  Uint8List? _capturedBytes;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras != null && _cameras!.isNotEmpty) {
        _controller = CameraController(_cameras![0], ResolutionPreset.medium);
        await _controller!.initialize();
        if (mounted) setState(() => _isInitialized = true);
      } else {
        if (mounted) setState(() => _cameraUnavailable = true);
      }
    } catch (e) {
      debugPrint('Error init camera: $e');
      if (mounted) setState(() => _cameraUnavailable = true);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  String _formattedTimestamp() {
    final now = DateTime.now();
    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');
    return 'Hari ini, $hh:$mm WIB';
  }

  Future<void> _capturePhoto() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Kamera belum siap. Gunakan opsi Tanpa Foto di bawah jika menguji tanpa kamera.',
          ),
        ),
      );
      return;
    }

    if (_capturing) return;
    setState(() => _capturing = true);

    try {
      final image = await controller.takePicture();
      final bytes = await image.readAsBytes();
      if (!mounted) return;
      setState(() {
        _capturing = false;
        _capturedFile = image;
        _capturedBytes = bytes;
      });
    } catch (e) {
      debugPrint('Error take picture: $e');
      if (mounted) {
        setState(() => _capturing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengambil foto: $e')),
        );
      }
    }
  }

  Future<void> _openNoPhotoPage() async {
    final result = await Navigator.of(context).push<Map<String, String>>(
      MaterialPageRoute(
        builder: (_) => NoPhotoReportPage(elderName: widget.elderName),
      ),
    );
    if (result != null && mounted) {
      final reason = result['reason'];
      if (reason != null && reason.isNotEmpty) {
        Navigator.of(context).pop(<String, String>{
          'no_photo_reason': reason,
          if ((result['notes'] ?? '').isNotEmpty) 'notes': result['notes']!,
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPreview = _capturedFile != null && _capturedBytes != null;
    final subjectText = widget.houseLabel != null
        ? '${widget.elderName} — ${widget.houseLabel}'
        : widget.elderName;

    return Scaffold(
      backgroundColor: AppColors.surfaceBackground,
      body: SafeArea(
        child: Column(
          children: [
            // Header ala Group-5.png & Group-6.png
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
              child: Row(
                children: [
                  _CamBackButton(
                    onTap: () {
                      if (isPreview) {
                        setState(() {
                          _capturedFile = null;
                          _capturedBytes = null;
                        });
                      } else {
                        Navigator.pop(context);
                      }
                    },
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      isPreview ? 'Preview Hasil Foto' : 'Foto Kunjungan',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: isPreview
                          ? AppColors.emeraldSoft
                          : AppColors.redSoft,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: isPreview
                            ? AppColors.emeraldBorder
                            : AppColors.redBorder,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isPreview
                              ? Icons.check_rounded
                              : Icons.lock_outline_rounded,
                          size: 12,
                          color: isPreview
                              ? AppColors.emeraldDark
                              : AppColors.redText,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isPreview ? 'SIAP KIRIM' : 'TANPA GALERI',
                          style: TextStyle(
                            color: isPreview
                                ? AppColors.emeraldDark
                                : AppColors.redText,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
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
                children: isPreview
                    ? _buildPreviewBody(subjectText)
                    : _buildCaptureBody(subjectText),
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
                child: isPreview
                    ? FilledButton.icon(
                        key: const Key('confirm-send-photo-button'),
                        onPressed: () =>
                            Navigator.of(context).pop(_capturedFile),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.emeraldPrimary,
                          minimumSize: const Size(double.infinity, 52),
                        ),
                        icon: const Icon(Icons.check_rounded, size: 19),
                        label: const Text('Kirim Bukti Kunjungan Sekarang'),
                      )
                    : FilledButton.icon(
                        key: const Key('camera-no-photo-button'),
                        onPressed: _openNoPhotoPage,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.navyDark,
                          minimumSize: const Size(double.infinity, 52),
                        ),
                        icon: const Icon(Icons.privacy_tip_outlined, size: 18),
                        label: const Text(
                          'Pilih Alasan Tanpa Foto (Martabat Lansia) →',
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildCaptureBody(String subjectText) {
    return [
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.navyDark,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.emeraldPrimary,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.circle, size: 7, color: Colors.white),
                      SizedBox(width: 5),
                      Text(
                        'LIVE CAMERA',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  _formattedTimestamp(),
                  style: const TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Container(
              height: 210,
              width: double.infinity,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppColors.statusHijau.withValues(alpha: 0.65),
                  width: 1.5,
                ),
              ),
              child: _isInitialized && _controller != null
                  ? Stack(
                      fit: StackFit.expand,
                      children: [
                        CameraPreview(_controller!),
                        Align(
                          alignment: Alignment.bottomCenter,
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            color: AppColors.navyDark.withValues(alpha: 0.68),
                            child: Text(
                              '$subjectText • Terenkripsi AES-256',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    )
                  : Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _cameraUnavailable
                                ? Icons.videocam_off_outlined
                                : Icons.person_outline_rounded,
                            color: const Color(0xFF34D399),
                            size: 46,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            subjectText,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _cameraUnavailable
                                ? 'Kamera tidak tersedia pada browser/emulator ini. Gunakan tombol Tanpa Foto di bawah.'
                                : 'Terenkripsi AES-256 (Hapus otomatis 7 hari)',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Color(0xFF94A3B8),
                              fontSize: 11.5,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
            const SizedBox(height: 22),
            GestureDetector(
              onTap: _capturePhoto,
              child: Container(
                width: 68,
                height: 68,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2.5),
                ),
                child: Container(
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFF22C55E),
                  ),
                  child: _capturing
                      ? const Padding(
                          padding: EdgeInsets.all(14),
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : null,
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
      const SizedBox(height: 14),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Lansia Tidak Nyaman / Sedang Istirahat?',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13.5,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).pop(
                      <String, String>{
                        'no_photo_reason': 'Lansia sedang beristirahat',
                      },
                    ),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 38),
                      foregroundColor: AppColors.emeraldDark,
                      side: const BorderSide(color: AppColors.emeraldBorder),
                      backgroundColor: AppColors.emeraldSoft,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    icon: const Icon(Icons.bedtime_outlined, size: 15),
                    label: const Text(
                      'Sedang Tidur',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).pop(
                      <String, String>{
                        'no_photo_reason': 'Tidak nyaman difoto',
                      },
                    ),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 38),
                      foregroundColor: AppColors.textPrimary,
                      backgroundColor: AppColors.surfaceBackground,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    icon: const Icon(Icons.privacy_tip_outlined, size: 15),
                    label: const Text(
                      'Menolak Foto',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ];
  }

  List<Widget> _buildPreviewBody(String subjectText) {
    return [
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF064E3B),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.emeraldPrimary,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.circle, size: 7, color: Colors.white),
                      SizedBox(width: 5),
                      Text(
                        'LIVE CAMERA',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  _formattedTimestamp(),
                  style: const TextStyle(
                    color: Color(0xFFA7F3D0),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              height: 220,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: AppColors.navyDark,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: const Color(0xFF34D399),
                  width: 1.5,
                ),
              ),
              child: Image.memory(
                _capturedBytes!,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '✓ $subjectText',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 13.5,
              ),
            ),
            const SizedBox(height: 2),
            const Text(
              'Terenkripsi AES-256 (Hapus otomatis 7 hari)',
              style: TextStyle(
                color: Color(0xFFA7F3D0),
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hasil Cek: ${widget.checkedPoints}/3 Poin Aman (Status ${widget.statusLabel})',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13.5,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () {
                      setState(() {
                        _capturedFile = null;
                        _capturedBytes = null;
                      });
                    },
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 38),
                      foregroundColor: AppColors.emeraldDark,
                      side: const BorderSide(color: AppColors.emeraldPrimary),
                      backgroundColor: AppColors.emeraldSoft,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    icon: const Icon(Icons.refresh_rounded, size: 15),
                    label: const Text(
                      'Ambil Foto Ulang',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceBackground,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.borderSubtle),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.lock_outline_rounded,
                          size: 14,
                          color: AppColors.slateMuted,
                        ),
                        SizedBox(width: 5),
                        Text(
                          'Terenkripsi ke RT & Wali',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.slateMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ];
  }
}

class _CamBackButton extends StatelessWidget {
  const _CamBackButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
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
    );
  }
}
