import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import '../../core/theme/theme.dart';

class LiveCameraPage extends StatefulWidget {
  const LiveCameraPage({super.key, required this.elderName});

  final String elderName;

  @override
  State<LiveCameraPage> createState() => _LiveCameraPageState();
}

class _LiveCameraPageState extends State<LiveCameraPage> {
  CameraController? _controller;
  List<CameraDescription>? _cameras;
  bool _isInitialized = false;
  bool _cameraUnavailable = false;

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Kamera Kunjungan: ${widget.elderName}'),
        backgroundColor: AppColors.navyDark,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Expanded(
            child: _isInitialized && _controller != null
                ? CameraPreview(_controller!)
                : _cameraUnavailable
                    ? Container(
                        width: double.infinity,
                        color: AppColors.navyDark,
                        padding: const EdgeInsets.all(24),
                        child: const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.videocam_off_outlined,
                              color: Colors.white70,
                              size: 54,
                            ),
                            SizedBox(height: 12),
                            Text(
                              'Kamera tidak tersedia pada browser/emulator ini.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            ),
                            SizedBox(height: 6),
                            Text(
                              'Gunakan tombol "Kirim Tanpa Foto" di bawah jika lansia sedang beristirahat atau kamera tidak tersedia.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      )
                    : const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.emeraldPrimary,
                        ),
                      ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.all(20),
              color: AppColors.navyDark,
              child: Column(
                children: [
                  const Text(
                    'Wajib ambil foto langsung di tempat (Tanpa Galeri)',
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      OutlinedButton(
                        key: const Key('camera-no-photo-button'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white38),
                        ),
                        onPressed: () {
                          _showNoPhotoReasonDialog(context);
                        },
                        child: const Text('Kirim Tanpa Foto'),
                      ),
                      FloatingActionButton(
                        backgroundColor: AppColors.emeraldPrimary,
                        onPressed: () async {
                          final controller = _controller;
                          if (controller == null ||
                              !controller.value.isInitialized) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Kamera belum siap. Gunakan "Kirim Tanpa Foto" jika menguji di browser/emulator.',
                                ),
                              ),
                            );
                            return;
                          }
                          try {
                            final image = await controller.takePicture();
                            if (!context.mounted) return;
                            Navigator.pop(context, image.path);
                          } catch (e) {
                            debugPrint('Error take picture: $e');
                          }
                        },
                        child:
                            const Icon(Icons.camera_alt, color: Colors.white),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showNoPhotoReasonDialog(BuildContext context) {
    showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Alasan Tanpa Foto'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('Lansia sedang beristirahat'),
              onTap: () =>
                  Navigator.pop(dialogContext, 'Lansia sedang beristirahat'),
            ),
            ListTile(
              title: const Text('Tidak nyaman difoto'),
              onTap: () =>
                  Navigator.pop(dialogContext, 'Tidak nyaman difoto'),
            ),
          ],
        ),
      ),
    ).then((reason) {
      if (reason != null && context.mounted) {
        Navigator.pop(context, {'no_photo_reason': reason});
      }
    });
  }
}
