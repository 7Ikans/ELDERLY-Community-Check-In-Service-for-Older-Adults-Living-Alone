import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client.dart';

class ElderRepository {
  ElderRepository(this._apiClient);

  final ElderlyApiClient _apiClient;

  Future<ElderSummary> createElder({
    required String name,
    required int age,
    required String address,
    String? houseNumber,
    String? medicalHistory,
    String? notes,
    String? microClusterId,
    String? microCluster,
    required bool explicitConsent,
    String monitoringMode = 'SMARTBAND',
  }) async {
    final response = await _apiClient
        .post(
          '/elders',
          body: {
            'name': name,
            'age': age,
            'address': address,
            if (houseNumber != null && houseNumber.trim().isNotEmpty)
              'houseNumber': houseNumber.trim(),
            if (medicalHistory != null && medicalHistory.trim().isNotEmpty)
              'medicalHistory': medicalHistory.trim(),
            if (notes != null && notes.trim().isNotEmpty)
              'notes': notes.trim(),
            if (microClusterId != null && microClusterId.trim().isNotEmpty)
              'microClusterId': microClusterId.trim(),
            if (microCluster != null && microCluster.trim().isNotEmpty)
              'microCluster': microCluster.trim(),
            'explicitConsent': explicitConsent,
            'monitoringMode': monitoringMode,
          },
        )
        .timeout(const Duration(seconds: 6));

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode != 201 && response.statusCode != 200) {
      throw Exception(
        decoded['message'] as String? ?? 'Gagal mendaftarkan profil lansia.',
      );
    }

    return ElderSummary.fromJson(decoded['elder'] as Map<String, dynamic>);
  }

  Future<ElderSummary> updateElder({
    required String elderId,
    required String name,
    required int age,
    required String address,
    String? houseNumber,
    String? medicalHistory,
    String? notes,
    String? microClusterId,
    String? microCluster,
    String? monitoringMode,
  }) async {
    final response = await _apiClient
        .patch(
          '/elders/$elderId',
          body: {
            'name': name,
            'age': age,
            'address': address,
            'houseNumber': houseNumber?.trim().isEmpty ?? true
                ? '-'
                : houseNumber!.trim(),
            'medicalHistory': medicalHistory?.trim() ?? '',
            'notes': notes?.trim() ?? '',
            'microClusterId': microClusterId,
            if (microCluster != null && microCluster.trim().isNotEmpty)
              'microCluster': microCluster.trim(),
            ...?((monitoringMode != null)
                ? {'monitoringMode': monitoringMode}
                : null),
          },
        )
        .timeout(const Duration(seconds: 6));

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode != 200) {
      throw Exception(
        decoded['message'] as String? ?? 'Gagal memperbarui profil lansia.',
      );
    }

    return ElderSummary.fromJson(decoded['elder'] as Map<String, dynamic>);
  }

  Future<String> pairDevice({
    required String elderId,
    required String deviceId,
    bool wifiProvisioned = false,
  }) async {
    final response = await _apiClient
        .post(
          '/elders/$elderId/device',
          body: {
            'deviceId': deviceId.trim().toUpperCase(),
            'wifiProvisioned': wifiProvisioned,
          },
        )
        .timeout(const Duration(seconds: 6));

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode != 200) {
      throw Exception(
        decoded['message'] as String? ?? 'Gagal melakukan pairing gelang.',
      );
    }
    return decoded['message'] as String? ?? 'Gelang berhasil dipasangkan.';
  }

  Future<String> unpairDevice({required String elderId}) async {
    final response = await _apiClient
        .delete('/elders/$elderId/device')
        .timeout(const Duration(seconds: 6));

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode != 200) {
      throw Exception(
        decoded['message'] as String? ?? 'Gagal melepas pairing gelang.',
      );
    }
    return decoded['message'] as String? ?? 'Pairing gelang berhasil dilepas.';
  }
}

final elderRepositoryProvider = Provider<ElderRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return ElderRepository(apiClient);
});
