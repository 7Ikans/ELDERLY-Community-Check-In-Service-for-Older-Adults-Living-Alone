import 'package:web_socket_channel/web_socket_channel.dart';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class WebSocketService {
  late WebSocketChannel channel;
  final WidgetRef ref;

  WebSocketService(this.ref, String rtId) {
    // Sesuaikan URL dengan env Anda
    channel = WebSocketChannel.connect(
      Uri.parse('ws://your-server-url/rt/$rtId'),
    );

    channel.stream.listen((message) {
      final data = jsonDecode(message);
      _handleEvent(data);
    });
  }

  void _handleEvent(dynamic data) {
    final event = data['type'];
    if (event == 'alert.created') {
      // Navigasi ke Layar Alarm Full Screen secara otomatis
      // Gunakan global navigator key
      navigatorKey.currentState?.push(MaterialPageRoute(builder: (_) => FullScreenAlarmPage(
        alertId: data['alertId'],
        elderName: data['elderName'],
        address: data['address'],
        alertType: data['type'],
      )));
    }
    // ... logic lain
  }
}
