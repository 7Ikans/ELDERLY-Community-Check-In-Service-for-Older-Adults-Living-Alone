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
    'ADMIN_RT registers elder with Explicit Consent, pairs device, and unpairs existing device',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final jsonHeaders = {'content-type': 'application/json; charset=utf-8'};
      final recordedRequests = <http.Request>[];
      var elder1Paired = true;

      final mockClient = MockClient((request) async {
        recordedRequests.add(request);
        final path = request.url.path;

        if (path.endsWith('/elders') && request.method == 'GET') {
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
                  'houseNumber': '12',
                  'microCluster': 'Klaster A',
                  'microClusterId': 'cluster-a',
                  'currentStatusColor': 'HIJAU',
                  'monitoringMode':
                      elder1Paired ? 'SMARTBAND' : 'CONTINGENCY_VISIT_ONLY',
                  'medicalHistory': 'Riwayat darah tinggi',
                  'explicitConsent': true,
                  'device': elder1Paired
                      ? {
                          'deviceId': 'BAND-001',
                          'status': 'ONLINE',
                          'isOnline': true,
                          'isPaired': true,
                          'battery': 85,
                        }
                      : null,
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
              'role': 'ADMIN_RT',
              'dataMinimizationActive': false,
              'volunteers': [
                {
                  'id': 'demo-volunteer',
                  'name': 'Mbak Siti Aminah',
                  'isAvailable': true,
                },
              ],
              'elders': [],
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
                    'elders': [],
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

        if (path.endsWith('/elders') && request.method == 'POST') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode({
              'message': 'Profil berhasil didaftarkan.',
              'elder': {
                'id': 'elder-new-1',
                'name': body['name'],
                'age': body['age'],
                'address': body['address'],
                'houseNumber': body['houseNumber'] ?? '-',
                'microCluster': 'Klaster A',
                'currentStatusColor': 'HIJAU',
                'monitoringMode': 'SMARTBAND',
                'explicitConsent': body['explicitConsent'],
              },
            }),
            201,
            headers: jsonHeaders,
          );
        }

        if (path.endsWith('/elders/elder-new-1/device') &&
            request.method == 'POST') {
          return http.Response(
            jsonEncode({
              'message': 'Gelang BAND-099 berhasil dipasangkan.',
              'device': {
                'deviceId': 'BAND-099',
                'status': 'ONLINE',
                'isPaired': true,
              },
            }),
            200,
            headers: jsonHeaders,
          );
        }

        if (path.endsWith('/elders/elder-1/device') &&
            request.method == 'DELETE') {
          elder1Paired = false;
          return http.Response(
            jsonEncode({
              'message': 'Pairing gelang BAND-001 berhasil dilepas.',
              'deviceId': 'BAND-001',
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

      // 1. Masuk sebagai Ketua RT
      await tester.ensureVisible(find.byKey(const Key('role-button-ADMIN_RT')));
      await tester.tap(find.byKey(const Key('role-button-ADMIN_RT')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('admin-add-elder-button')), findsOneWidget);
      expect(find.text('BAND-001 • Terpasang (ONLINE)'), findsOneWidget);

      // 2. Uji Unpair pada Ibu Sumarni
      await tester.scrollUntilVisible(
        find.byKey(const Key('pair-elder-btn-elder-1')),
        150,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('pair-elder-btn-elder-1')));
      await tester.pumpAndSettle();

      expect(find.text('BAND-001'), findsOneWidget);
      await tester.tap(find.byKey(const Key('unpair-device-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm-unpair-device-button')));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      final deleteReq = recordedRequests.lastWhere(
        (r) =>
            r.method == 'DELETE' && r.url.path.endsWith('/elders/elder-1/device'),
      );
      expect(deleteReq.headers['x-demo-role'], 'ADMIN_RT');

      // Kembali ke Beranda RT dan scroll kembali ke atas
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView).first, const Offset(0, 400));
      await tester.pumpAndSettle();

      // 3. Buka Wizard + Lansia -> Profil -> Explicit Consent -> Pairing BAND-099
      await tester.tap(find.byKey(const Key('admin-add-elder-button')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('elder-name-field')),
        'Mbah Darmo',
      );
      await tester.enterText(find.byKey(const Key('elder-age-field')), '75');
      await tester.enterText(
        find.byKey(const Key('elder-address-field')),
        'Jl. Mawar No. 9',
      );

      final nextBtn = find.byKey(const Key('wizard-next-to-consent'));
      await tester.ensureVisible(nextBtn);
      await tester.pumpAndSettle();
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();

      // Step 2: Tombol simpan nonaktif jika consent belum dicentang
      final consentSubmit = tester.widget<FilledButton>(
        find.byKey(const Key('consent-submit-button')),
      );
      expect(consentSubmit.onPressed, isNull);

      await tester.ensureVisible(
        find.byKey(const Key('explicit-consent-checkbox')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('explicit-consent-checkbox')));
      await tester.pumpAndSettle();

      final consentSubmitEnabled = tester.widget<FilledButton>(
        find.byKey(const Key('consent-submit-button')),
      );
      expect(consentSubmitEnabled.onPressed, isNotNull);

      await tester.ensureVisible(find.byKey(const Key('consent-submit-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('consent-submit-button')));
      await tester.pumpAndSettle();

      final postElderReq = recordedRequests.lastWhere(
        (r) => r.method == 'POST' && r.url.path.endsWith('/elders'),
      );
      expect(jsonDecode(postElderReq.body)['explicitConsent'], true);

      // Step 3: Pairing Gelang Manual BAND-099
      expect(find.text('Pairing Gelang Wajib'), findsOneWidget);
      await tester.ensureVisible(
        find.byKey(const Key('manual-device-id-field')),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('manual-device-id-field')),
        'BAND-099',
      );
      await tester.tap(find.byKey(const Key('pair-device-submit-button')));
      await tester.pumpAndSettle();

      final pairReq = recordedRequests.lastWhere(
        (r) =>
            r.method == 'POST' &&
            r.url.path.endsWith('/elders/elder-new-1/device'),
      );
      expect(jsonDecode(pairReq.body)['deviceId'], 'BAND-099');

      // Step 4: Koneksi WiFi Gelang muncul
      expect(find.text('Koneksi WiFi Gelang'), findsOneWidget);
    },
  );
}
