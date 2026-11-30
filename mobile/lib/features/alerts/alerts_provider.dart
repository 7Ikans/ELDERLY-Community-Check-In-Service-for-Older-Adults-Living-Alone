import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client.dart';
import '../../core/providers/demo_role_provider.dart';

class AlertElderInfo {
  const AlertElderInfo({
    required this.id,
    required this.name,
    required this.address,
    required this.houseNumber,
    required this.microCluster,
  });

  factory AlertElderInfo.fromJson(Map<String, dynamic> json) {
    return AlertElderInfo(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? 'Lansia',
      address: json['address'] as String? ?? '-',
      houseNumber: json['houseNumber'] as String? ?? '-',
      microCluster: json['microCluster'] as String? ?? '-',
    );
  }

  final String id;
  final String name;
  final String address;
  final String houseNumber;
  final String microCluster;
}

class AlertUserInfo {
  const AlertUserInfo({
    required this.id,
    required this.name,
    this.phone,
    this.role,
  });

  factory AlertUserInfo.fromJson(Map<String, dynamic> json) {
    return AlertUserInfo(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '-',
      phone: json['phone'] as String?,
      role: json['role'] as String?,
    );
  }

  final String id;
  final String name;
  final String? phone;
  final String? role;
}

class AlertItem {
  const AlertItem({
    required this.id,
    required this.elderId,
    required this.type,
    required this.state,
    required this.title,
    required this.escalationLevel,
    required this.handledByFamily,
    required this.createdAt,
    required this.elder,
    this.description,
    this.vitalSnapshot,
    this.claimedBy,
    this.claimedAt,
    this.resolvedBy,
    this.resolvedAt,
    this.visitOutcome,
    this.resolutionNotes,
  });

  factory AlertItem.fromJson(Map<String, dynamic> json) {
    final elderJson = json['elder'] as Map<String, dynamic>? ?? const {};
    final claimedJson = json['claimedBy'] as Map<String, dynamic>?;
    final resolvedJson = json['resolvedBy'] as Map<String, dynamic>?;
    final vitalJson = json['vitalSnapshot'] as Map<String, dynamic>?;

    return AlertItem(
      id: json['id'] as String,
      elderId: json['elderId'] as String? ?? (elderJson['id'] as String? ?? ''),
      type: json['type'] as String? ?? 'MEDICAL_EARLY_WARNING',
      state: json['state'] as String? ?? 'SEARCHING',
      title: json['title'] as String? ?? 'Peringatan Pemantauan',
      description: json['description'] as String?,
      vitalSnapshot: vitalJson,
      escalationLevel: (json['escalationLevel'] as num?)?.toInt() ?? 0,
      handledByFamily: json['handledByFamily'] as bool? ?? false,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      elder: AlertElderInfo.fromJson(elderJson),
      claimedBy:
          claimedJson != null ? AlertUserInfo.fromJson(claimedJson) : null,
      claimedAt: json['claimedAt'] != null
          ? DateTime.tryParse(json['claimedAt'] as String)
          : null,
      resolvedBy:
          resolvedJson != null ? AlertUserInfo.fromJson(resolvedJson) : null,
      resolvedAt: json['resolvedAt'] != null
          ? DateTime.tryParse(json['resolvedAt'] as String)
          : null,
      visitOutcome: json['visitOutcome'] as String?,
      resolutionNotes: json['resolutionNotes'] as String?,
    );
  }

  final String id;
  final String elderId;
  final String type;
  final String state;
  final String title;
  final String? description;
  final Map<String, dynamic>? vitalSnapshot;
  final int escalationLevel;
  final bool handledByFamily;
  final DateTime createdAt;
  final AlertElderInfo elder;
  final AlertUserInfo? claimedBy;
  final DateTime? claimedAt;
  final AlertUserInfo? resolvedBy;
  final DateTime? resolvedAt;
  final String? visitOutcome;
  final String? resolutionNotes;
}

class AlertsRepository {
  AlertsRepository(this._apiClient);

  final ElderlyApiClient _apiClient;

  Future<List<AlertItem>> fetchAlerts() async {
    final response =
        await _apiClient.get('/alerts').timeout(const Duration(seconds: 6));
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode != 200) {
      throw Exception(
        decoded['message'] as String? ?? 'Gagal memuat daftar peringatan.',
      );
    }
    final list = decoded['alerts'] as List<dynamic>? ?? const [];
    return list
        .map((e) => AlertItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<AlertItem> claimAlert(
    String alertId, {
    bool handledByFamily = false,
  }) async {
    final response = await _apiClient
        .post(
          '/alerts/$alertId/claim',
          body: {'handledByFamily': handledByFamily},
        )
        .timeout(const Duration(seconds: 6));
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode != 200) {
      throw Exception(
        decoded['message'] as String? ?? 'Gagal mengklaim kasus.',
      );
    }
    return AlertItem.fromJson(decoded['alert'] as Map<String, dynamic>);
  }

  Future<AlertItem> resolveAlert(
    String alertId, {
    required String outcome,
    String? notes,
  }) async {
    final response = await _apiClient
        .post(
          '/alerts/$alertId/resolve',
          body: {
            'outcome': outcome,
            if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
          },
        )
        .timeout(const Duration(seconds: 6));
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode != 200) {
      throw Exception(
        decoded['message'] as String? ?? 'Gagal menutup kasus.',
      );
    }
    return AlertItem.fromJson(decoded['alert'] as Map<String, dynamic>);
  }

  Future<AlertItem> simulateDemoAlert({
    String? elderId,
    String type = 'SMART_FALL_ALERT',
  }) async {
    final response = await _apiClient
        .post(
          '/alerts/simulate',
          body: {
            'elderId': ?elderId,
            'type': type,
          },
        )
        .timeout(const Duration(seconds: 6));
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode != 201 && response.statusCode != 200) {
      throw Exception(
        decoded['message'] as String? ?? 'Gagal memicu simulasi alarm.',
      );
    }
    return AlertItem.fromJson(decoded['alert'] as Map<String, dynamic>);
  }
}

final alertsRepositoryProvider = Provider<AlertsRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return AlertsRepository(apiClient);
});

final alertsFutureProvider =
    FutureProvider.autoDispose<List<AlertItem>>((ref) async {
  final session = ref.watch(demoRoleProvider);
  if (session == null) return const [];
  return ref.watch(alertsRepositoryProvider).fetchAlerts();
});
