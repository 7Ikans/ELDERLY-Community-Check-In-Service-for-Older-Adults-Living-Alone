import 'package:flutter/material.dart';
import 'package:elderly_mobile/features/checkin/live_camera_page.dart';
import 'package:http/http.dart' as http;

class CheckInFormPage extends StatefulWidget {
  final String elderId;
  final String elderName;

  const CheckInFormPage({super.key, required this.elderId, required this.elderName});

  @override
  State<CheckInFormPage> createState() => _CheckInFormPageState();
}

class _CheckInFormPageState extends State<CheckInFormPage> {
  String status = 'AMAN';
  bool conscious = true;
  bool foodMedicine = true;
  TextEditingController complaintsController = TextEditingController();

  Future<void> _submitCheckIn(String? imagePath) async {
    // Implementasi POST ke /api/v1/checkin/${widget.elderId}/check-in
    // Gunakan http.MultipartRequest untuk kirim foto
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Check-in berhasil!')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Check-in: ${widget.elderName}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SwitchListTile(title: const Text('Sadar & Responsif'), value: conscious, onChanged: (v) => setState(() => conscious = v)),
          SwitchListTile(title: const Text('Makanan/Obat Teratur'), value: foodMedicine, onChanged: (v) => setState(() => foodMedicine = v)),
          DropdownButtonFormField(
            value: status,
            items: ['AMAN', 'BUTUH_PERHATIAN', 'DARURAT'].map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
            onChanged: (v) => setState(() => status = v!),
          ),
          TextField(controller: complaintsController, decoration: const InputDecoration(labelText: 'Keluhan / Catatan')),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () async {
              final result = await Navigator.push(context, MaterialPageRoute(builder: (_) => LiveCameraPage(elderName: widget.elderName)));
              if (result != null) _submitCheckIn(result);
            },
            child: const Text('Ambil Foto & Kirim'),
          ),
        ],
      ),
    );
  }
}
