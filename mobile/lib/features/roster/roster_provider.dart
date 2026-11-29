import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client.dart';
import '../../core/providers/demo_role_provider.dart';
import 'roster_models.dart';

class RosterRepository {
  RosterRepository(this._apiClient);

  final ElderlyApiClient _apiClient;

  Future<RosterDashboardData> fetchRoster() async {
    final response =
        await _apiClient.get('/roster').timeout(const Duration(seconds: 6));
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode != 200) {
      throw Exception(
        decoded['message'] as String? ?? 'Gagal memuat jadwal piket.',
      );
    }
    return RosterDashboardData.fromJson(decoded);
  }

  Future<String> saveRoster({
    String? rosterId,
    String? microClusterId,
    required String microClusterName,
    String? areaNote,
    required List<String> elderIds,
    required String scheduleLabel,
    required String visitWindowStart,
    required String visitWindowEnd,
    required String visitDays,
    required String primaryVolunteerId,
    required String backupVolunteerId,
  }) async {
    final response = await _apiClient
        .put(
          '/roster',
          body: {
            ...?((rosterId != null) ? {'rosterId': rosterId} : null),
            ...?((microClusterId != null)
                ? {'microClusterId': microClusterId}
                : null),
            'microClusterName': microClusterName,
            'areaNote': areaNote,
            'elderIds': elderIds,
            'scheduleLabel': scheduleLabel,
            'visitWindowStart': visitWindowStart,
            'visitWindowEnd': visitWindowEnd,
            'visitDays': visitDays,
            'primaryVolunteerId': primaryVolunteerId,
            'backupVolunteerId': backupVolunteerId,
          },
        )
        .timeout(const Duration(seconds: 6));

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception(
        decoded['message'] as String? ?? 'Gagal menyimpan pengaturan roster.',
      );
    }
    return decoded['message'] as String? ?? 'Roster berhasil disimpan.';
  }

  Future<AvailabilityUpdateResult> updateAvailability({
    required bool isAvailable,
    String? reason,
  }) async {
    final response = await _apiClient
        .patch(
          '/roster/availability',
          body: {
            'isAvailable': isAvailable,
            if (reason != null && reason.trim().isNotEmpty)
              'reason': reason.trim(),
          },
        )
        .timeout(const Duration(seconds: 6));

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode != 200) {
      throw Exception(
        decoded['message'] as String? ?? 'Gagal mengubah status ketersediaan.',
      );
    }
    return AvailabilityUpdateResult.fromJson(decoded);
  }
}

final rosterRepositoryProvider = Provider<RosterRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return RosterRepository(apiClient);
});

final rosterDashboardProvider =
    FutureProvider.autoDispose<RosterDashboardData>((ref) async {
  final session = ref.watch(demoRoleProvider);
  if (session == null) {
    return const RosterDashboardData(
      role: '',
      dataMinimizationActive: false,
      rosters: [],
    );
  }
  final repository = ref.watch(rosterRepositoryProvider);
  return repository.fetchRoster();
});
