import 'dart:convert';
import 'package:elderly_mobile/core/network/api_client.dart';
import 'package:elderly_mobile/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets(
    'Demo Role Switcher, RBAC bottom navigation (5/5/4 tabs), and automatic HTTP headers',
    (WidgetTester tester) async {
      final recordedRequests = <http.Request>[];

      final mockClient = MockClient((request) async {
        recordedRequests.add(request);
        final roleHeader = request.headers['x-demo-role'];

        if (roleHeader == 'ADMIN_RT') {
          return http.Response(
            jsonEncode({
              'role': 'ADMIN_RT',
              'dataMinimizationActive': false,
              'elders': [
                {
                  'id': 'elder-1',
                  'name': 'Ibu Sumarni',
                  'age': 72,
                  'address': 'Jl. Melati No. 12',
                  'microCluster': 'Klaster A',
                  'currentStatusColor': 'HIJAU',
                  'monitoringMode': 'SMARTBAND',
                  'medicalHistory': 'Catatan keluarga: tekanan darah cenderung tinggi',
                  'device': {'isOnline': true, 'battery': 85},
                  'vitalLogs': [
                    {'bpm': 76, 'spo2': 97, 'temp': 34.1},
                  ],
                },
              ],
            }),
            200,
          );
        }

        if (roleHeader == 'VOLUNTEER') {
          return http.Response(
            jsonEncode({
              'role': 'VOLUNTEER',
              'dataMinimizationActive': true,
              'elders': [
                {
                  'id': 'elder-2',
                  'name': 'Pak Hardjo',
                  'age': 78,
                  'address': 'Jl. Melati No. 15',
                  'microCluster': 'Klaster A',
                  'currentStatusColor': 'KUNING',
                  'monitoringMode': 'SMARTBAND',
                  'device': {'isOnline': true, 'battery': 62},
                  'vitalLogs': [
                    {'bpm': 104, 'spo2': 94, 'temp': 35.2},
                  ],
                },
              ],
            }),
            200,
          );
        }

        return http.Response(
          jsonEncode({
            'role': 'FAMILY',
            'dataMinimizationActive': false,
            'elders': [
              {
                'id': 'elder-1',
                'name': 'Ibu Sumarni',
                'age': 72,
                'address': 'Jl. Melati No. 12',
                'microCluster': 'Klaster A',
                'currentStatusColor': 'HIJAU',
                'monitoringMode': 'SMARTBAND',
                'medicalHistory': 'Catatan keluarga: tekanan darah cenderung tinggi',
                'device': {'isOnline': true, 'battery': 85},
                'vitalLogs': [
                  {'bpm': 76, 'spo2': 97, 'temp': 34.1},
                ],
              },
            ],
          }),
          200,
        );
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            httpClientProvider.overrideWithValue(mockClient),
          ],
          child: const ElderlyApp(),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Layar awal menampilkan Pilih Peran Demo dengan 3 tombol
      expect(find.text('Pilih Peran Demo'), findsOneWidget);
      expect(find.byKey(const Key('role-button-ADMIN_RT')), findsOneWidget);
      expect(find.byKey(const Key('role-button-VOLUNTEER')), findsOneWidget);
      expect(find.byKey(const Key('role-button-FAMILY')), findsOneWidget);

      // 2. Pilih Ketua RT -> 5 tab & header ADMIN_RT
      await tester.ensureVisible(find.byKey(const Key('role-button-ADMIN_RT')));
      await tester.tap(find.byKey(const Key('role-button-ADMIN_RT')));
      await tester.pumpAndSettle();

      expect(find.byType(NavigationDestination), findsNWidgets(5));
      expect(find.text('Beranda RT'), findsWidgets);
      expect(find.text('Piket & Kunjungan'), findsOneWidget);
      expect(find.text('Peringatan'), findsOneWidget);
      expect(find.text('Riwayat'), findsOneWidget);
      expect(find.text('Pengaturan'), findsOneWidget);

      expect(recordedRequests, isNotEmpty);
      expect(recordedRequests.last.headers['x-demo-user-id'], 'demo-admin-rt');
      expect(recordedRequests.last.headers['x-demo-role'], 'ADMIN_RT');

      // 3. Ganti peran via tombol pintas AppBar ke Relawan -> 5 tab & header VOLUNTEER
      await tester.tap(find.byKey(const Key('appbar-switch-role-button')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('sheet-role-VOLUNTEER')));
      await tester.pumpAndSettle();

      expect(find.byType(NavigationDestination), findsNWidgets(5));
      expect(find.text('Beranda Relawan'), findsWidgets);
      expect(find.text('Piket & Kunjungan'), findsOneWidget);
      expect(recordedRequests.last.headers['x-demo-user-id'], 'demo-volunteer');
      expect(recordedRequests.last.headers['x-demo-role'], 'VOLUNTEER');

      // 4. Ganti peran ke Keluarga -> 4 tab (tanpa Piket & Kunjungan) & header FAMILY
      await tester.tap(find.byKey(const Key('appbar-switch-role-button')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('sheet-role-FAMILY')));
      await tester.pumpAndSettle();

      expect(find.byType(NavigationDestination), findsNWidgets(4));
      expect(find.text('Beranda Keluarga'), findsWidgets);
      expect(find.text('Piket & Kunjungan'), findsNothing);
      expect(find.text('Peringatan'), findsOneWidget);
      expect(find.text('Riwayat'), findsOneWidget);
      expect(find.text('Pengaturan'), findsOneWidget);
      expect(recordedRequests.last.headers['x-demo-user-id'], 'demo-family');
      expect(recordedRequests.last.headers['x-demo-role'], 'FAMILY');
    },
  );
}
