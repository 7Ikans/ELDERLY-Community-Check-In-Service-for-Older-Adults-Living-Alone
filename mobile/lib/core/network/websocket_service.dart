import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../../features/alerts/alerts_provider.dart';
import '../../features/alerts/dispatch_provider.dart';
import '../../features/alerts/full_screen_alarm_page.dart';
import '../../features/elders/vital_provider.dart';
import '../../main.dart';
import '../providers/demo_role_provider.dart';
import 'api_client.dart';

enum WsConnectionStatus {
  disconnected,
  connecting,
  connected,
}

class WsConnectionStatusNotifier extends Notifier<WsConnectionStatus> {
  @override
  WsConnectionStatus build() => WsConnectionStatus.disconnected;

  void setStatus(WsConnectionStatus status) {
    state = status;
  }
}

final wsConnectionStatusProvider =
    NotifierProvider<WsConnectionStatusNotifier, WsConnectionStatus>(
  WsConnectionStatusNotifier.new,
);

class WebSocketService {
  WebSocketService(
    this.ref,
    this.rtId, {
    required this.wsBaseUrl,
  }) {
    _connect();
  }

  final Ref ref;
  final String rtId;
  final String wsBaseUrl;

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  Timer? _reconnectTimer;
  bool _disposed = false;
  String? _lastShownAlertId;

  void _connect() {
    if (_disposed) return;
    _setStatus(WsConnectionStatus.connecting);

    try {
      final uri = Uri.parse('$wsBaseUrl/rt/$rtId');
      final ch = WebSocketChannel.connect(uri);
      _channel = ch;

      ch.ready.then((_) {
        if (!_disposed && _channel == ch) {
          _setStatus(WsConnectionStatus.connected);
        }
      }).catchError((Object err) {
        debugPrint('WebSocket ready error: $err');
        _scheduleReconnect();
      });

      _subscription = ch.stream.listen(
        (message) {
          if (_disposed) return;
          _setStatus(WsConnectionStatus.connected);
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
          _scheduleReconnect();
        },
        onDone: () {
          debugPrint('WebSocket closed.');
          _scheduleReconnect();
        },
        cancelOnError: true,
      );
    } catch (e) {
      debugPrint('WebSocket connect exception: $e');
      _scheduleReconnect();
    }
  }

  void _setStatus(WsConnectionStatus status) {
    if (_disposed) return;
    Future.microtask(() {
      if (!_disposed) {
        ref.read(wsConnectionStatusProvider.notifier).setStatus(status);
      }
    });
  }

  void _scheduleReconnect() {
    if (_disposed) return;
    _setStatus(WsConnectionStatus.disconnected);
    _subscription?.cancel();
    _subscription = null;
    _channel = null;

    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 3), () {
      if (!_disposed) {
        _connect();
      }
    });
  }

  void _handleEvent(Map<String, dynamic> data) {
    final event = data['type'] as String?;
    switch (event) {
      case 'telemetry.updated':
        final elderId = data['elderId'] as String?;
        if (elderId != null && elderId.isNotEmpty) {
          ref.read(liveTelemetryProvider.notifier).upsert(
                LiveTelemetrySnapshot(
                  elderId: elderId,
                  deviceId: data['deviceId'] as String? ?? '',
                  bpm: (data['bpm'] as num?)?.toInt(),
                  spo2: (data['spo2'] as num?)?.toInt(),
                  temp: (data['temp'] as num?)?.toDouble(),
                  signalQuality: (data['signalQuality'] as num?)?.toInt(),
                  battery: (data['battery'] as num?)?.toInt(),
                  charging: data['charging'] as bool?,
                  worn: data['worn'] as bool?,
                  isOnline: data['isOnline'] as bool? ?? true,
                  statusColor: data['statusColor'] as String?,
                  recordedAt: data['recordedAt'] != null
                      ? DateTime.tryParse(data['recordedAt'] as String)
                      : DateTime.now(),
                ),
              );
          ref.invalidate(vitalLogsProvider(elderId));
        }
        break;

      case 'device.status':
        final elderId = data['elderId'] as String?;
        if (elderId != null && elderId.isNotEmpty) {
          ref.read(liveTelemetryProvider.notifier).upsert(
                LiveTelemetrySnapshot(
                  elderId: elderId,
                  deviceId: data['deviceId'] as String? ?? '',
                  isOnline: data['isOnline'] as bool?,
                  worn: data['worn'] as bool?,
                  statusColor: data['statusColor'] as String?,
                  recordedAt: data['ts'] != null
                      ? DateTime.tryParse(data['ts'] as String)
                      : DateTime.now(),
                ),
              );
          ref.invalidate(eldersFutureProvider);
        }
        break;

      case 'alert.created':
        ref.read(dispatchProvider.notifier).updateState(DispatchState.searching);
        ref.invalidate(alertsFutureProvider);
        ref.invalidate(eldersFutureProvider);

        final alertId = data['alertId'] as String? ?? '';
        if (alertId.isNotEmpty && alertId == _lastShownAlertId) {
          break;
        }
        _lastShownAlertId = alertId;

        final rawSnapshot = data['vitalSnapshot'];
        final vitalSnapshot = rawSnapshot is Map<String, dynamic>
            ? rawSnapshot
            : null;

        appNavigatorKey.currentState?.push(
          MaterialPageRoute<void>(
            builder: (_) => FullScreenAlarmPage(
              alertId: alertId,
              elderName: data['elderName'] as String? ?? 'Lansia',
              address: data['address'] as String? ?? '-',
              alertType: data['alertType'] as String? ??
                  'Indikasi Peringatan Dini (Non-Diagnostik)',
              vitalSnapshot: vitalSnapshot,
            ),
          ),
        );
        break;

      case 'alert.claimed':
        ref.read(dispatchProvider.notifier).updateState(DispatchState.claimed);
        ref.invalidate(alertsFutureProvider);
        ref.invalidate(eldersFutureProvider);
        break;

      case 'alert.resolved':
        ref.read(dispatchProvider.notifier).updateState(DispatchState.resolved);
        ref.invalidate(alertsFutureProvider);
        ref.invalidate(eldersFutureProvider);
        break;

      case 'alert.escalated':
        ref.invalidate(alertsFutureProvider);
        break;
    }
  }

  void dispose() {
    _disposed = true;
    _reconnectTimer?.cancel();
    _subscription?.cancel();
    _channel?.sink.close();
  }
}

bool _isFlutterTestBinding() {
  final bindingName = WidgetsBinding.instance.runtimeType.toString();
  return bindingName.contains('Test');
}

final webSocketServiceProvider = Provider.autoDispose<WebSocketService?>((ref) {
  final session = ref.watch(demoRoleProvider);
  final wsBaseUrl = ref.watch(wsBaseUrlProvider);

  if (session == null || _isFlutterTestBinding()) {
    return null;
  }

  final service = WebSocketService(
    ref,
    'RT-01',
    wsBaseUrl: wsBaseUrl,
  );
  ref.onDispose(() {
    service.dispose();
  });
  return service;
});
