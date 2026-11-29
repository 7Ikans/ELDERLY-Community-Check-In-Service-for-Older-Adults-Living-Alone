import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import '../models/demo_role.dart';
import '../providers/demo_role_provider.dart';

final apiBaseUrlProvider = Provider<String>((ref) {
  const configured = String.fromEnvironment('API_BASE_URL');
  if (configured.isNotEmpty) {
    return configured;
  }
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    return 'http://10.0.2.2:3000/api/v1';
  }
  return 'http://localhost:3000/api/v1';
});

final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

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
    this.latestBpm,
    this.latestSpo2,
    this.latestTemp,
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
      latestBpm: (latestVital?['bpm'] as num?)?.toInt(),
      latestSpo2: (latestVital?['spo2'] as num?)?.toInt(),
      latestTemp: (latestVital?['temp'] as num?)?.toDouble(),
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
  final int? latestBpm;
  final int? latestSpo2;
  final double? latestTemp;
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
