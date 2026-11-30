import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

final vitalLogsProvider = FutureProvider.family<List<dynamic>, String>((ref, elderId) async {
  final response = await http.get(Uri.parse('http://localhost:3000/api/v1/elders/$elderId/vitals'));
  if (response.statusCode == 200) {
    return jsonDecode(response.body)['vitalLogs'];
  }
  return [];
});
