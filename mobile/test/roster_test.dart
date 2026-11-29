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
    'ADMIN_RT manages micro-clusters and VOLUNTEER unavailable toggle redirects to backup',
    (WidgetTester tester) async {
      var volunteerAvailable = true;
      var scheduleLabelA = 'Kunjungan Pagi';
      final recordedRequests = <http.Request>[];

      final jsonHeaders = {'content-type': 'application/json; charset=utf-8'};
      final mockClient = MockClient((request) async {
        recordedRequests.add(request);
        final path = request.url.path;

        if (path.endsWith('/elders')) {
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
          final isVolunteer = request.headers['x-demo-role'] == 'VOLUNTEER';
          return http.Response(
            jsonEncode({
              'role': request.headers['x-demo-role'],
              'dataMinimizationActive': isVolunteer,
              'currentUser': isVolunteer
                  ? {
                      'id': 'demo-volunteer',
                      'name': 'Mbak Siti Aminah',
                      'phone': '081234560002',
                      'microCluster': 'Klaster A',
                      'isAvailable': volunteerAvailable,
                      'isUnavailable': !volunteerAvailable,
                    }
                  : null,
              'volunteers': [
                {
                  'id': 'demo-volunteer',
                  'name': 'Mbak Siti Aminah',
                  'isAvailable': volunteerAvailable,
                  'isUnavailable': !volunteerAvailable,
                },
                {
                  'id': 'demo-volunteer-backup',
                  'name': 'Pak Joko Susilo',
                  'isAvailable': true,
                  'isUnavailable': false,
                },
              ],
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
                {
                  'id': 'elder-2',
                  'name': 'Pak Hardjo',
                  'age': 78,
                  'address': 'Jl. Melati No. 15',
                  'houseNumber': '15',
                  'microCluster': 'Klaster A',
                  'currentStatusColor': 'KUNING',
                  'monitoringMode': 'SMARTBAND',
                  'isPausedAway': false,
                },
              ],
              'rosters': [
                {
                  'id': 'roster-cluster-a-pagi',
                  'scheduleLabel': scheduleLabelA,
                  'visitWindowStart': '07:00',
                  'visitWindowEnd': '10:00',
                  'visitDays': 'Setiap Hari',
                  'isRedirected': !volunteerAvailable,
                  'redirectReason': volunteerAvailable
                      ? null
                      : 'Relawan Utama menandai Tidak Tersedia (Unavailable)',
                  'microCluster': {
                    'id': 'cluster-a',
                    'name': 'Klaster A',
                    'areaNote': 'Gang Melati (No. 12–15)',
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
                      {
                        'id': 'elder-2',
                        'name': 'Pak Hardjo',
                        'age': 78,
                        'address': 'Jl. Melati No. 15',
                        'houseNumber': '15',
                        'microCluster': 'Klaster A',
                        'currentStatusColor': 'KUNING',
                        'monitoringMode': 'SMARTBAND',
                        'isPausedAway': false,
                      },
                    ],
                  },
                  'primaryVolunteer': {
                    'id': 'demo-volunteer',
                    'name': 'Mbak Siti Aminah',
                    'isAvailable': volunteerAvailable,
                  },
                  'backupVolunteer': {
                    'id': 'demo-volunteer-backup',
                    'name': 'Pak Joko Susilo',
                    'isAvailable': true,
                  },
                  'activeVolunteer': volunteerAvailable
                      ? {
                          'id': 'demo-volunteer',
                          'name': 'Mbak Siti Aminah',
                          'isAvailable': true,
                        }
                      : {
                          'id': 'demo-volunteer-backup',
                          'name': 'Pak Joko Susilo',
                          'isAvailable': true,
                        },
                },
              ],
            }),
            200,
            headers: jsonHeaders,
          );
        }

        if (path.endsWith('/roster') && request.method == 'PUT') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          scheduleLabelA = body['scheduleLabel'] as String;
          return http.Response(
            jsonEncode({
              'message':
                  'Pembagian mikro-klaster dan jadwal piket berhasil disimpan.',
              'roster': {},
            }),
            200,
            headers: jsonHeaders,
          );
        }

        if (path.endsWith('/roster/availability') &&
            request.method == 'PATCH') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          volunteerAvailable = body['isAvailable'] as bool;
          return http.Response(
            jsonEncode({
              'message':
                  'Status Anda kini Tidak Tersedia. Jadwal kunjungan dan piket darurat dialihkan otomatis ke Pak Joko Susilo.',
              'user': {
                'id': 'demo-volunteer',
                'name': 'Mbak Siti Aminah',
                'isAvailable': volunteerAvailable,
                'isUnavailable': !volunteerAvailable,
              },
              'redirectedCount': volunteerAvailable ? 0 : 1,
              'affectedRosters': [],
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

      // 1. Masuk sebagai Ketua RT dan buka tab Piket & Kunjungan
      await tester.ensureVisible(find.byKey(const Key('role-button-ADMIN_RT')));
      await tester.tap(find.byKey(const Key('role-button-ADMIN_RT')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Piket & Kunjungan'));
      await tester.pumpAndSettle();

      expect(find.text('Klaster A — Gang Melati (No. 12–15)'), findsOneWidget);
      expect(find.text('2/3 Rumah'), findsOneWidget);

      // Tap kartu summary Tim Relawan dan Klaster & Piket
      await tester.tap(find.byKey(const Key('summary-volunteers-card')));
      await tester.pumpAndSettle();
      expect(find.text('Tim Relawan RT'), findsOneWidget);
      Navigator.of(tester.element(find.text('Tim Relawan RT'))).pop();
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('summary-clusters-card')));
      await tester.pumpAndSettle();
      expect(find.text('Kelola Klaster & Jadwal RT'), findsOneWidget);
      Navigator.of(
        tester.element(find.text('Kelola Klaster & Jadwal RT')),
      ).pop();
      await tester.pumpAndSettle();

      // Edit roster melalui bottom sheet
      final editRosterBtn =
          find.byKey(const Key('edit-roster-roster-cluster-a-pagi'));
      await tester.scrollUntilVisible(
        editRosterBtn,
        150,
        scrollable: find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        ).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(editRosterBtn);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('roster-schedule-label-field')),
        'Kunjungan Pagi Baru',
      );
      final saveRosterBtn = find.byKey(const Key('save-roster-submit-button'));
      await tester.scrollUntilVisible(
        saveRosterBtn,
        150,
        scrollable: find
            .descendant(
              of: find.byType(BottomSheet),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(saveRosterBtn);
      await tester.pumpAndSettle();

      final putRequest = recordedRequests.lastWhere(
        (r) => r.method == 'PUT' && r.url.path.endsWith('/roster'),
      );
      expect(putRequest.headers['x-demo-role'], 'ADMIN_RT');
      expect(
        find.textContaining('Kunjungan Pagi Baru'),
        findsOneWidget,
      );

      // 2. Ganti ke Relawan dan uji toggle Unavailable -> auto redirect ke Pak Joko Susilo
      await tester.tap(find.byKey(const Key('appbar-switch-role-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('sheet-role-VOLUNTEER')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Piket & Kunjungan'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('volunteer-unavailable-switch')));
      await tester.pumpAndSettle();

      expect(find.text('Alihkan ke Relawan Cadangan?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('confirm-unavailable-button')));
      await tester.pumpAndSettle();

      final patchRequest = recordedRequests.lastWhere(
        (r) =>
            r.method == 'PATCH' &&
            r.url.path.endsWith('/roster/availability'),
      );
      expect(patchRequest.headers['x-demo-role'], 'VOLUNTEER');
      expect(jsonDecode(patchRequest.body)['isAvailable'], false);

      expect(find.text('Dialihkan ke Cadangan'), findsOneWidget);
      expect(
        find.text('Penanggung Jawab Aktif: Pak Joko Susilo'),
        findsOneWidget,
      );

      final volunteerScrollable = find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('Ibu Sumarni (72 th)'),
        150,
        scrollable: volunteerScrollable,
      );
      expect(find.text('Ibu Sumarni (72 th)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Pak Hardjo (78 th)'),
        150,
        scrollable: volunteerScrollable,
      );
      expect(find.text('Pak Hardjo (78 th)'), findsOneWidget);
    },
  );
}
