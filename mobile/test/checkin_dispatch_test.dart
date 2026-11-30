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
    'VOLUNTEER check-in flow, Full-Screen Alarm claim/resolve, and FAMILY Live Dispatch 3-State',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final jsonHeaders = {'content-type': 'application/json; charset=utf-8'};
      final recordedRequests = <http.Request>[];

      var alert1State = 'SEARCHING';
      var alert2State = 'SEARCHING';
      var alert2HandledByFamily = false;

      final mockClient = MockClient((request) async {
        recordedRequests.add(request);
        final path = request.url.path;

        if (path.endsWith('/elders') && request.method == 'GET') {
          return http.Response(
            jsonEncode({
              'role': request.headers['x-demo-role'],
              'dataMinimizationActive':
                  request.headers['x-demo-role'] == 'VOLUNTEER',
              'elders': [
                {
                  'id': 'elder-1',
                  'name': 'Ibu Sumarni',
                  'age': 72,
                  'address': 'Jl. Melati No. 12',
                  'houseNumber': '12',
                  'microCluster': 'Klaster A',
                  'currentStatusColor': 'HIJAU',
                  'monitoringMode': 'SMARTBAND',
                },
              ],
            }),
            200,
            headers: jsonHeaders,
          );
        }

        if (path.endsWith('/roster') && request.method == 'GET') {
          return http.Response(
            jsonEncode({
              'role': 'VOLUNTEER',
              'dataMinimizationActive': true,
              'currentUser': {
                'id': 'demo-volunteer',
                'name': 'Mbak Siti Aminah',
                'isAvailable': true,
              },
              'rosters': [
                {
                  'id': 'roster-cluster-a-pagi',
                  'scheduleLabel': 'Kunjungan Pagi',
                  'visitWindowStart': '07:00',
                  'visitWindowEnd': '10:00',
                  'visitDays': 'Setiap Hari',
                  'isRedirected': false,
                  'microCluster': {
                    'id': 'cluster-a',
                    'name': 'Klaster A',
                    'elders': [
                      {
                        'id': 'elder-1',
                        'name': 'Ibu Sumarni',
                        'age': 72,
                        'address': 'Jl. Melati No. 12',
                        'houseNumber': '12',
                        'microCluster': 'Klaster A',
                        'currentStatusColor': 'HIJAU',
                        'monitoringMode': 'SMARTBAND',
                        'isPausedAway': false,
                      },
                    ],
                  },
                  'primaryVolunteer': {
                    'id': 'demo-volunteer',
                    'name': 'Mbak Siti Aminah',
                    'isAvailable': true,
                  },
                  'backupVolunteer': {
                    'id': 'demo-volunteer-backup',
                    'name': 'Pak Joko Susilo',
                    'isAvailable': true,
                  },
                  'activeVolunteer': {
                    'id': 'demo-volunteer',
                    'name': 'Mbak Siti Aminah',
                    'isAvailable': true,
                  },
                },
              ],
            }),
            200,
            headers: jsonHeaders,
          );
        }

        if (path.endsWith('/elders/elder-1/check-in') &&
            request.method == 'POST') {
          return http.Response(
            jsonEncode({
              'message': 'Check-in kunjungan berhasil dikirim.',
              'checkIn': {'id': 'chk-1', 'status': 'AMAN'},
            }),
            201,
            headers: jsonHeaders,
          );
        }

        if (path.endsWith('/alerts') && request.method == 'GET') {
          final isFamily = request.headers['x-demo-role'] == 'FAMILY';
          return http.Response(
            jsonEncode({
              'alerts': [
                if (!isFamily)
                  {
                    'id': 'alert-demo-1',
                    'elderId': 'elder-1',
                    'type': 'SMART_FALL_ALERT',
                    'state': alert1State,
                    'title': 'Kemungkinan jatuh terdeteksi oleh gelang pintar',
                    'vitalSnapshot': {'bpm': 112, 'spo2': 91, 'temp': 35.1},
                    'escalationLevel': 1,
                    'handledByFamily': false,
                    'createdAt': DateTime.now().toIso8601String(),
                    'elder': {
                      'id': 'elder-1',
                      'name': 'Ibu Sumarni',
                      'address': 'Jl. Melati No. 12',
                      'houseNumber': '12',
                      'microCluster': 'Klaster A',
                    },
                    'claimedBy': alert1State == 'SEARCHING'
                        ? null
                        : {
                            'id': 'demo-volunteer',
                            'name': 'Mbak Siti Aminah',
                            'phone': '081234560002',
                          },
                    'visitOutcome':
                        alert1State == 'RESOLVED' ? 'AMAN' : null,
                  }
                else
                  {
                    'id': 'alert-demo-2',
                    'elderId': 'elder-1',
                    'type': 'SMART_FALL_ALERT',
                    'state': alert2State,
                    'title': 'Kemungkinan jatuh terdeteksi oleh gelang pintar',
                    'vitalSnapshot': {'bpm': 110, 'spo2': 92, 'temp': 34.8},
                    'escalationLevel': 1,
                    'handledByFamily': alert2HandledByFamily,
                    'createdAt': DateTime.now().toIso8601String(),
                    'elder': {
                      'id': 'elder-1',
                      'name': 'Ibu Sumarni',
                      'address': 'Jl. Melati No. 12',
                      'houseNumber': '12',
                      'microCluster': 'Klaster A',
                    },
                    'claimedBy': alert2State == 'SEARCHING'
                        ? null
                        : {
                            'id': 'demo-family',
                            'name': 'Mas Andi Wijaya',
                            'phone': '081234560003',
                          },
                  },
              ],
            }),
            200,
            headers: jsonHeaders,
          );
        }

        if (path.endsWith('/alerts/alert-demo-1/claim') &&
            request.method == 'POST') {
          alert1State = 'CLAIMED';
          return http.Response(
            jsonEncode({
              'message': 'Kasus berhasil diklaim.',
              'alert': {
                'id': 'alert-demo-1',
                'elderId': 'elder-1',
                'type': 'SMART_FALL_ALERT',
                'state': 'CLAIMED',
                'title': 'Kemungkinan jatuh terdeteksi oleh gelang pintar',
                'escalationLevel': 1,
                'handledByFamily': false,
                'createdAt': DateTime.now().toIso8601String(),
                'elder': {
                  'id': 'elder-1',
                  'name': 'Ibu Sumarni',
                  'address': 'Jl. Melati No. 12',
                  'houseNumber': '12',
                  'microCluster': 'Klaster A',
                },
                'claimedBy': {
                  'id': 'demo-volunteer',
                  'name': 'Mbak Siti Aminah',
                },
              },
            }),
            200,
            headers: jsonHeaders,
          );
        }

        if (path.endsWith('/alerts/alert-demo-1/resolve') &&
            request.method == 'POST') {
          alert1State = 'RESOLVED';
          return http.Response(
            jsonEncode({
              'message': 'Kasus berhasil ditutup.',
              'alert': {
                'id': 'alert-demo-1',
                'elderId': 'elder-1',
                'type': 'SMART_FALL_ALERT',
                'state': 'RESOLVED',
                'title': 'Kemungkinan jatuh terdeteksi oleh gelang pintar',
                'escalationLevel': 1,
                'handledByFamily': false,
                'visitOutcome': 'AMAN',
                'createdAt': DateTime.now().toIso8601String(),
                'elder': {
                  'id': 'elder-1',
                  'name': 'Ibu Sumarni',
                  'address': 'Jl. Melati No. 12',
                  'houseNumber': '12',
                  'microCluster': 'Klaster A',
                },
              },
            }),
            200,
            headers: jsonHeaders,
          );
        }

        if (path.endsWith('/alerts/alert-demo-2/claim') &&
            request.method == 'POST') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          alert2State = 'CLAIMED';
          alert2HandledByFamily = body['handledByFamily'] == true;
          return http.Response(
            jsonEncode({
              'message': 'Kasus berhasil diklaim.',
              'alert': {
                'id': 'alert-demo-2',
                'elderId': 'elder-1',
                'type': 'SMART_FALL_ALERT',
                'state': 'CLAIMED',
                'title': 'Kemungkinan jatuh terdeteksi oleh gelang pintar',
                'escalationLevel': 1,
                'handledByFamily': alert2HandledByFamily,
                'createdAt': DateTime.now().toIso8601String(),
                'elder': {
                  'id': 'elder-1',
                  'name': 'Ibu Sumarni',
                  'address': 'Jl. Melati No. 12',
                  'houseNumber': '12',
                  'microCluster': 'Klaster A',
                },
                'claimedBy': {
                  'id': 'demo-family',
                  'name': 'Mas Andi Wijaya',
                },
              },
            }),
            200,
            headers: jsonHeaders,
          );
        }

        return http.Response(
          jsonEncode({'error': 'NOT_FOUND'}),
          404,
          headers: jsonHeaders,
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

      // 1. Masuk sebagai Relawan -> Piket -> Check-In Tanpa Foto
      await tester.ensureVisible(
        find.byKey(const Key('role-button-VOLUNTEER')),
      );
      await tester.tap(find.byKey(const Key('role-button-VOLUNTEER')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Piket'));
      await tester.pumpAndSettle();

      final checkInBtn = find.byKey(const Key('checkin-elder-btn-elder-1'));
      await tester.ensureVisible(checkInBtn);
      await tester.pumpAndSettle();
      await tester.tap(checkInBtn);
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const Key('submit-without-photo-button')),
      );
      await tester.tap(find.byKey(const Key('submit-without-photo-button')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('reason-resting-option')));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      final checkInReq = recordedRequests.lastWhere(
        (r) =>
            r.method == 'POST' &&
            r.url.path.endsWith('/elders/elder-1/check-in'),
      );
      expect(checkInReq.headers['x-demo-role'], 'VOLUNTEER');
      expect(
        jsonDecode(checkInReq.body)['noPhotoReason'],
        'Lansia sedang beristirahat',
      );

      // 2. Buka Peringatan -> Layar Alarm Full-Screen -> Klaim -> Tutup Kasus
      await tester.tap(find.text('Peringatan'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('open-alarm-btn-alert-demo-1')));
      await tester.pumpAndSettle();

      expect(find.text('PERINGATAN DARURAT!'), findsOneWidget);
      await tester.tap(find.byKey(const Key('fullscreen-claim-button')));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      final claimReq = recordedRequests.lastWhere(
        (r) =>
            r.method == 'POST' && r.url.path.endsWith('/alerts/alert-demo-1/claim'),
      );
      expect(claimReq.headers['x-demo-role'], 'VOLUNTEER');

      await tester.tap(find.byKey(const Key('resolve-alert-btn-alert-demo-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm-resolve-alert-button')));
      await tester.pumpAndSettle();

      final resolveReq = recordedRequests.lastWhere(
        (r) =>
            r.method == 'POST' &&
            r.url.path.endsWith('/alerts/alert-demo-1/resolve'),
      );
      expect(jsonDecode(resolveReq.body)['outcome'], 'AMAN');
      expect(find.text('SELESAI (AMAN)'), findsOneWidget);

      // 3. Ganti Peran ke Keluarga -> Buka Live Dispatch 3-State -> Saya Tangani Sendiri
      await tester.tap(find.byKey(const Key('appbar-switch-role-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('sheet-role-FAMILY')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Peringatan'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('open-dispatch-btn-alert-demo-2')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Mencari Relawan Terdekat...'), findsOneWidget);
      expect(find.byKey(const Key('mute-alarm-button')), findsOneWidget);
      expect(find.text('112'), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const Key('family-handle-self-button')),
      );
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.byKey(const Key('family-handle-self-button')));
      await tester.pumpAndSettle();

      final famClaimReq = recordedRequests.lastWhere(
        (r) =>
            r.method == 'POST' && r.url.path.endsWith('/alerts/alert-demo-2/claim'),
      );
      expect(famClaimReq.headers['x-demo-role'], 'FAMILY');
      expect(jsonDecode(famClaimReq.body)['handledByFamily'], true);
      expect(find.text('Ditangani Sendiri oleh Keluarga'), findsOneWidget);
    },
  );
}
