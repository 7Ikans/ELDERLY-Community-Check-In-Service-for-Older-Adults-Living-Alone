import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import '../models/demo_role.dart';
import '../providers/demo_role_provider.dart';

String _defaultApiBaseUrl() {
  const configured = String.fromEnvironment('API_BASE_URL');
  if (configured.isNotEmpty) {
    return configured.endsWith('/')
        ? configured.substring(0, configured.length - 1)
        : configured;
  }
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    return 'http://10.0.2.2:3000/api/v1';
  }
  return 'http://localhost:3000/api/v1';
}

String _normalizeApiBaseUrl(String raw) {
  var trimmed = raw.trim();
  if (trimmed.isEmpty) return _defaultApiBaseUrl();
  if (!trimmed.startsWith('http://') && !trimmed.startsWith('https://')) {
    trimmed = 'http://$trimmed';
  }
  while (trimmed.endsWith('/')) {
    trimmed = trimmed.substring(0, trimmed.length - 1);
  }
  if (!trimmed.endsWith('/api/v1')) {
    trimmed = '$trimmed/api/v1';
  }
  return trimmed;
}

class ApiBaseUrlNotifier extends Notifier<String> {
  @override
  String build() => _defaultApiBaseUrl();

  void setServerUrl(String input) {
    state = _normalizeApiBaseUrl(input);
  }

  void reset() {
    state = _defaultApiBaseUrl();
  }
}

final apiBaseUrlProvider = NotifierProvider<ApiBaseUrlNotifier, String>(
  ApiBaseUrlNotifier.new,
);

final wsBaseUrlProvider = Provider<String>((ref) {
  final apiUrl = ref.watch(apiBaseUrlProvider);
  final uri = Uri.tryParse(apiUrl);
  if (uri == null || uri.host.isEmpty) {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'ws://10.0.2.2:3000';
    }
    return 'ws://localhost:3000';
  }
  final wsScheme = uri.scheme == 'https' ? 'wss' : 'ws';
  final portSegment = uri.hasPort ? ':${uri.port}' : '';
  return '$wsScheme://${uri.host}$portSegment';
});

final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

class LiveTelemetrySnapshot {
  const LiveTelemetrySnapshot({
    required this.elderId,
    required this.deviceId,
    this.bpm,
    this.spo2,
    this.temp,
    this.signalQuality,
    this.battery,
    this.charging,
    this.worn,
    this.isOnline,
    this.statusColor,
    this.recordedAt,
  });

  final String elderId;
  final String deviceId;
  final int? bpm;
  final int? spo2;
  final double? temp;
  final int? signalQuality;
  final int? battery;
  final bool? charging;
  final bool? worn;
  final bool? isOnline;
  final String? statusColor;
  final DateTime? recordedAt;

  LiveTelemetrySnapshot merge(LiveTelemetrySnapshot next) {
    return LiveTelemetrySnapshot(
      elderId: next.elderId,
      deviceId: next.deviceId.isNotEmpty ? next.deviceId : deviceId,
      bpm: next.bpm ?? bpm,
      spo2: next.spo2 ?? spo2,
      temp: next.temp ?? temp,
      signalQuality: next.signalQuality ?? signalQuality,
      battery: next.battery ?? battery,
      charging: next.charging ?? charging,
      worn: next.worn ?? worn,
      isOnline: next.isOnline ?? isOnline,
      statusColor: next.statusColor ?? statusColor,
      recordedAt: next.recordedAt ?? recordedAt,
    );
  }
}

class LiveTelemetryNotifier
    extends Notifier<Map<String, LiveTelemetrySnapshot>> {
  @override
  Map<String, LiveTelemetrySnapshot> build() => const {};

  void upsert(LiveTelemetrySnapshot snapshot) {
    final current = state[snapshot.elderId];
    state = {
      ...state,
      snapshot.elderId:
          current != null ? current.merge(snapshot) : snapshot,
    };
  }

  void clear() {
    state = const {};
  }
}

final liveTelemetryProvider = NotifierProvider<LiveTelemetryNotifier,
    Map<String, LiveTelemetrySnapshot>>(
  LiveTelemetryNotifier.new,
);

class ElderSummary {
  const ElderSummary({
    required this.id,
    required this.name,
    required this.age,
    required this.address,
    required this.microCluster,
    required this.currentStatusColor,
    required this.monitoringMode,
    this.houseNumber = '-',
    this.microClusterId,
    this.medicalHistory,
    this.notes,
    this.explicitConsent = true,
    this.deviceId,
    this.deviceStatus,
    this.deviceIsPaired = false,
    this.deviceOnline,
    this.deviceBattery,
    this.deviceCharging,
    this.deviceWorn,
    this.latestBpm,
    this.latestSpo2,
    this.latestTemp,
    this.latestSignalQuality,
    this.latestRecordedAt,
  });

  factory ElderSummary.fromJson(Map<String, dynamic> json) {
    final device = json['device'] as Map<String, dynamic>?;
    final vitalLogs = json['vitalLogs'] as List<dynamic>?;
    final latestVital = (vitalLogs != null && vitalLogs.isNotEmpty)
        ? vitalLogs.first as Map<String, dynamic>
        : null;
    final parsedDeviceId = device?['deviceId'] as String?;
    final parsedPaired =
        device?['isPaired'] as bool? ?? (parsedDeviceId != null);

    return ElderSummary(
      id: json['id'] as String,
      name: json['name'] as String,
      age: (json['age'] as num).toInt(),
      address: json['address'] as String,
      houseNumber: json['houseNumber'] as String? ?? '-',
      microCluster: json['microCluster'] as String? ?? '-',
      microClusterId: json['microClusterId'] as String?,
      currentStatusColor: json['currentStatusColor'] as String? ?? 'HIJAU',
      monitoringMode: json['monitoringMode'] as String? ?? 'SMARTBAND',
      medicalHistory: json['medicalHistory'] as String?,
      notes: json['notes'] as String?,
      explicitConsent: json['explicitConsent'] as bool? ?? true,
      deviceId: parsedDeviceId,
      deviceStatus: device?['status'] as String?,
      deviceIsPaired: parsedPaired,
      deviceOnline: device?['isOnline'] as bool?,
      deviceBattery: (device?['battery'] as num?)?.toInt(),
      deviceCharging: device?['charging'] as bool? ??
          latestVital?['charging'] as bool?,
      deviceWorn:
          device?['worn'] as bool? ?? latestVital?['worn'] as bool?,
      latestBpm: (latestVital?['bpm'] as num?)?.toInt(),
      latestSpo2: (latestVital?['spo2'] as num?)?.toInt(),
      latestTemp: (latestVital?['temp'] as num?)?.toDouble(),
      latestSignalQuality: (latestVital?['signalQuality'] as num?)?.toInt(),
      latestRecordedAt: latestVital?['recordedAt'] != null
          ? DateTime.tryParse(latestVital!['recordedAt'] as String)
          : null,
    );
  }

  ElderSummary mergeWithLive(LiveTelemetrySnapshot? live) {
    if (live == null) return this;
    final online = live.isOnline ?? deviceOnline;
    return ElderSummary(
      id: id,
      name: name,
      age: age,
      address: address,
      houseNumber: houseNumber,
      microCluster: microCluster,
      microClusterId: microClusterId,
      currentStatusColor: live.statusColor ?? currentStatusColor,
      monitoringMode: monitoringMode,
      medicalHistory: medicalHistory,
      notes: notes,
      explicitConsent: explicitConsent,
      deviceId: deviceId ?? (live.deviceId.isNotEmpty ? live.deviceId : null),
      deviceStatus: online != null ? (online ? 'ONLINE' : 'OFFLINE') : deviceStatus,
      deviceIsPaired: deviceIsPaired,
      deviceOnline: online,
      deviceBattery: live.battery ?? deviceBattery,
      deviceCharging: live.charging ?? deviceCharging,
      deviceWorn: live.worn ?? deviceWorn,
      latestBpm: live.bpm ?? latestBpm,
      latestSpo2: live.spo2 ?? latestSpo2,
      latestTemp: live.temp ?? latestTemp,
      latestSignalQuality: live.signalQuality ?? latestSignalQuality,
      latestRecordedAt: live.recordedAt ?? latestRecordedAt,
    );
  }

  final String id;
  final String name;
  final int age;
  final String address;
  final String houseNumber;
  final String microCluster;
  final String? microClusterId;
  final String currentStatusColor;
  final String monitoringMode;
  final String? medicalHistory;
  final String? notes;
  final bool explicitConsent;
  final String? deviceId;
  final String? deviceStatus;
  final bool deviceIsPaired;
  final bool? deviceOnline;
  final int? deviceBattery;
  final bool? deviceCharging;
  final bool? deviceWorn;
  final int? latestBpm;
  final int? latestSpo2;
  final double? latestTemp;
  final int? latestSignalQuality;
  final DateTime? latestRecordedAt;
}

class ElderlyApiClient {
  ElderlyApiClient({
    required this.client,
    required this.baseUrl,
    required this.session,
  });

  final http.Client client;
  final String baseUrl;
  final DemoSession? session;

  Map<String, String> buildHeaders([Map<String, String>? extra]) {
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      ...?session?.toHeaders(),
      ...?extra,
    };
  }

  Uri _uri(String path) {
    final normalized = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$baseUrl$normalized');
  }

  Future<http.Response> get(String path, {Map<String, String>? headers}) {
    return client.get(_uri(path), headers: buildHeaders(headers));
  }

  Future<http.Response> post(
    String path, {
    Object? body,
    Map<String, String>? headers,
  }) {
    return client.post(
      _uri(path),
      headers: buildHeaders(headers),
      body: body != null ? jsonEncode(body) : null,
    );
  }

  Future<http.Response> put(
    String path, {
    Object? body,
    Map<String, String>? headers,
  }) {
    return client.put(
      _uri(path),
      headers: buildHeaders(headers),
      body: body != null ? jsonEncode(body) : null,
    );
  }

  Future<http.Response> patch(
    String path, {
    Object? body,
    Map<String, String>? headers,
  }) {
    return client.patch(
      _uri(path),
      headers: buildHeaders(headers),
      body: body != null ? jsonEncode(body) : null,
    );
  }

  Future<http.Response> delete(String path, {Map<String, String>? headers}) {
    return client.delete(_uri(path), headers: buildHeaders(headers));
  }

  Future<List<ElderSummary>> fetchElders() async {
    final response = await get('/elders').timeout(const Duration(seconds: 5));
    if (response.statusCode != 200) {
      throw Exception('Gagal memuat data lansia (${response.statusCode}).');
    }
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final rawList = decoded['elders'] as List<dynamic>? ?? const [];
    return rawList
        .map((item) => ElderSummary.fromJson(item as Map<String, dynamic>))
        .toList();
  }
}

final apiClientProvider = Provider<ElderlyApiClient>((ref) {
  final client = ref.watch(httpClientProvider);
  final baseUrl = ref.watch(apiBaseUrlProvider);
  final session = ref.watch(demoRoleProvider);
  return ElderlyApiClient(
    client: client,
    baseUrl: baseUrl,
    session: session,
  );
});

final eldersFutureProvider = FutureProvider.autoDispose<List<ElderSummary>>((ref) async {
  final session = ref.watch(demoRoleProvider);
  if (session == null) {
    return const [];
  }
  final apiClient = ref.watch(apiClientProvider);
  return apiClient.fetchElders();
});
