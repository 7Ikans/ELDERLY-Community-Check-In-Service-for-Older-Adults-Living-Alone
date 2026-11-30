import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client.dart';

final vitalLogsProvider =
    FutureProvider.autoDispose.family<List<dynamic>, String>(
  (ref, elderId) async {
    final apiClient = ref.watch(apiClientProvider);
    final response = await apiClient
        .get('/elders/$elderId/vitals')
        .timeout(const Duration(seconds: 6));
    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      return decoded['vitalLogs'] as List<dynamic>? ?? const [];
    }
    return const [];
  },
);
