import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../../features/alerts/dispatch_provider.dart';
import '../../features/alerts/full_screen_alarm_page.dart';
import '../../main.dart';

class WebSocketService {
  WebSocketService(
    this.ref,
    String rtId, {
    String wsBaseUrl = 'ws://localhost:3000',
  }) {
    channel = WebSocketChannel.connect(
      Uri.parse('$wsBaseUrl/rt/$rtId'),
    );

    channel.stream.listen(
      (message) {
        try {
          final data = jsonDecode(message.toString());
          if (data is Map<String, dynamic>) {
            _handleEvent(data);
          }
        } catch (e) {
          debugPrint('WebSocket parse error: $e');
        }
      },
      onError: (Object err) {
        debugPrint('WebSocket error: $err');
      },
    );
  }

  late final WebSocketChannel channel;
  final Ref ref;

  void _handleEvent(Map<String, dynamic> data) {
    final event = data['type'] as String?;
    switch (event) {
      case 'alert.created':
        appNavigatorKey.currentState?.push(
          MaterialPageRoute<void>(
            builder: (_) => FullScreenAlarmPage(
              alertId: data['alertId'] as String? ?? '',
              elderName: data['elderName'] as String? ?? 'Lansia',
              address: data['address'] as String? ?? '-',
              alertType: data['alertType'] as String? ??
                  'Indikasi Peringatan Dini (Non-Diagnostik)',
            ),
          ),
        );
        break;
      case 'alert.claimed':
        ref.read(dispatchProvider.notifier).updateState(DispatchState.claimed);
        break;
      case 'alert.resolved':
        ref.read(dispatchProvider.notifier).updateState(DispatchState.resolved);
        break;
    }
  }

  void dispose() {
    channel.sink.close();
  }
}
