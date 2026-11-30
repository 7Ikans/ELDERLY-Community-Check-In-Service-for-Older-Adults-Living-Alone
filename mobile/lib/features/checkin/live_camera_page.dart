import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

class LiveCameraPage extends StatefulWidget {
  final String elderName;
  const LiveCameraPage({super.key, required this.elderName});

  @byteContent
  @override
  State<LiveCameraPage> createState() => _LiveCameraPageState();
}

class _LiveCameraPageState extends State<LiveCameraPage> {
  CameraController? _controller;
  List<CameraDescription>? _cameras;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras!.isNotEmpty) {
        _controller = CameraController(_cameras![0], ResolutionPreset.medium);
        await _controller!.initialize();
        if (mounted) setState(() => _isInitialized = true);
      }
    } catch (e) {
      debugPrint('Error init camera: $e');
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
        backgroundColor: Colors.teal,
      ),
      body: Column(
        children: [
          Expanded(
            child: _isInitialized && _controller != null
                ? CameraPreview(_controller!)
                : const Center(child: CircularProgressIndicator()),
          ),
          Container(
            padding: const EdgeInsets.all(24),
            color: Colors.black87,
            child: Column(
              children: [
                const Text(
                  'Wajib ambil foto langsung di tempat (Tanpa Galeri)',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    // Tombol Kirim Tanpa Foto (FR-CHK-04)
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(foregroundColor: Colors.white),
                      onPressed: () {
                        _showNoPhotoReasonDialog(context);
                      },
                      child: const Text('Kirim Tanpa Foto'),
                    ),
                    // Tombol Ambil Foto
                    FloatingActionButton(
                      backgroundColor: Colors.teal,
                      onPressed: () async {
                        try {
                          final image = await _controller!.takePicture();
                          Navigator.pop(context, image.path);
                        } catch (e) {
                          debugPrint('Error take picture: $e');
                        }
                      },
                      child: const Icon(Icons.camera_alt, color: Colors.white),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showNoPhotoReasonDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Alasan Tanpa Foto'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('Lansia sedang beristirahat'),
              onTap: () => Navigator.pop(context, 'ISTIRAHAT'),
            ),
            ListTile(
              title: const Text('Tidak nyaman difoto'),
              onTap: () => Navigator.pop(context, 'TIDAK_NYAMAN'),
            ),
          ],
        ),
      ),
    ).then((reason) {
      if (reason != null) {
        Navigator.pop(context, {'no_photo_reason': reason});
      }
    });
  }
}
