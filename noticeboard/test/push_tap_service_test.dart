import 'dart:async';
import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:noticeboard/global/global_constants.dart';
import 'package:noticeboard/models/notice_detail_route_arguments.dart';
import 'package:noticeboard/routes/routing_constants.dart';
import 'package:noticeboard/services/auth/auth_repository.dart';
import 'package:noticeboard/services/deep_link/deep_link_service.dart';
import 'package:noticeboard/services/notifications/push_tap_service.dart';
import 'package:noticeboard/services/shared_http.dart' show getClient;

RemoteMessage push({String type = 'noticeboard_notice', String id = '42'}) =>
    RemoteMessage(
      data: {'type': type, 'noticeId': id},
      notification: const RemoteNotification(title: 'DOSW', body: 'Hostels'),
    );

void main() {
  late StreamController<RemoteMessage> taps;
  late StreamController<RemoteMessage> foreground;
  late PushTapService service;
  late List<String> requests;
  late bool online;
  late Map<String, Completer<void>> slow; // notices by id, sent when completed

  setUp(() {
    taps = StreamController<RemoteMessage>.broadcast();
    foreground = StreamController<RemoteMessage>.broadcast();
    service = PushTapService(
      initialMessage: () async => push(),
      taps: () => taps.stream,
      foregroundMessages: () => foreground.stream,
    );
    requests = [];
    online = true;
    slow = {};
    DeepLinkService.pendingNoticeId = null;
  });

  tearDown(() => service.cancel());

  // Screens are replaced by their names, since the real ones need a webview
  Future<void> inApp(WidgetTester tester, Future<void> Function() body,
      {required bool loggedIn}) async {
    FlutterSecureStorage.setMockInitialValues(
        loggedIn ? {'refreshToken': 'r', 'accessToken': 'expired'} : {});
    final client = MockClient((request) async {
      if (!online) throw http.ClientException('offline');
      requests.add('${request.method} ${request.url.path} '
          '${request.headers['Authorization'] ?? ''}');
      final path = request.url.path;
      if (path.endsWith('token_auth/obtain_pair/')) {
        return http.Response('{"refresh": "r"}', 200);
      }
      if (path.endsWith('token_auth/refresh/')) {
        return http.Response('{"access": "fresh"}', 200);
      }
      if (path.endsWith('who_am_i/')) {
        return http.Response(
            jsonEncode({
              'fullName': 'A',
              'roles': [
                {
                  'data': {
                    'currentYear': 1,
                    'branch': {
                      'name': 'CE',
                      'degree': {'name': 'BTech'}
                    }
                  }
                }
              ]
            }),
            200);
      }
      if (path.contains('/noticeboard/new/')) {
        final String id = request.url.pathSegments[3];
        await slow[id]?.future;
        return http.Response(
            jsonEncode({
              'id': int.parse(id),
              'title': 'Hostels',
              'content': '',
              'datetimeModified': '2026-12-12T10:00:00Z',
              'banner': {'name': 'DOSW'},
              'read': false,
              'starred': false,
            }),
            200);
      }
      return http.Response('{}', 200);
    });

    getClient = client;
    await http.runWithClient(() async {
      await tester.pumpWidget(MaterialApp(
        navigatorKey: navigatorKey,
        scaffoldMessengerKey: snackKey,
        initialRoute: '/',
        onGenerateRoute: (settings) {
          final arguments = settings.arguments;
          final String text = arguments is NoticeDetailArgument
              ? 'notice ${arguments.noticeIntro.id}'
              : settings.name!;
          return MaterialPageRoute(
              settings: settings,
              builder: (_) => Scaffold(body: Text(text)));
        },
      ));
      await body();
    }, () => client);
  }

  test('reads the notice id, and only from noticeboard pushes', () {
    expect(PushTapService.noticeIdFromData(push().data), '42');
    expect(PushTapService.noticeIdFromData(push(type: 'placement').data), null);
    expect(PushTapService.noticeIdFromData(push(id: 'abc').data), null);
    expect(
        PushTapService.noticeIdFromData({'type': 'noticeboard_notice'}), null);
    expect(PushTapService.noticeIdFromData({}), null);
  });

  test('reads the push that launched the app, and survives a failure',
      () async {
    expect(await service.initialNoticeId(), '42');
    final broken = PushTapService(initialMessage: () async => throw 'no');
    expect(await broken.initialNoticeId(), null);
  });

  testWidgets('a tap opens the notice on top of home with a fresh token',
      (tester) async {
    await inApp(tester, loggedIn: true, () async {
      service.listen();
      taps.add(push());
      await tester.pumpAndSettle();

      expect(find.text('notice 42'), findsOneWidget);
      expect(requests, contains('GET /api/noticeboard/new/42/ Bearer fresh'));
      expect(requests.any((r) => r.contains('star_read')), isTrue);

      navigatorKey.currentState!.pop();
      await tester.pumpAndSettle();
      expect(find.text(bottomNavigationRoute), findsOneWidget);
    });
  });

  testWidgets('a slow older tap does not replace the notice of a newer one',
      (tester) async {
    await inApp(tester, loggedIn: true, () async {
      slow['41'] = Completer<void>();
      service.listen();
      taps.add(push(id: '41'));
      await tester.pumpAndSettle();
      taps.add(push());
      await tester.pumpAndSettle();
      expect(find.text('notice 42'), findsOneWidget);

      slow['41']!.complete();
      await tester.pumpAndSettle();
      expect(find.text('notice 42'), findsOneWidget);
    });
  });

  testWidgets('a tap during the launch opens after it', (tester) async {
    await inApp(tester, loggedIn: true, () async {
      await service.initialNoticeId();
      taps.add(push(id: '43'));
      await tester.pumpAndSettle();
      expect(find.text('/'), findsOneWidget);

      service.listen();
      await tester.pumpAndSettle();
      expect(find.text('notice 43'), findsOneWidget);
    });
  });

  testWidgets('a tap while logged out opens the notice after login, once',
      (tester) async {
    await inApp(tester, loggedIn: false, () async {
      service.listen();
      taps.add(push());
      await tester.pumpAndSettle();
      expect(find.text('notice 42'), findsNothing);
      expect(requests, isEmpty);

      final context = navigatorKey.currentContext!;
      await AuthRepository().signInWithUsernamePassword(
          username: 'u', password: 'p', context: context);
      await tester.pumpAndSettle();
      expect(find.text('notice 42'), findsOneWidget);
      expect(DeepLinkService.pendingNoticeId, null);
    });
  });

  testWidgets('a push in the foreground shows a banner that opens it',
      (tester) async {
    await inApp(tester, loggedIn: true, () async {
      service.listen();
      foreground.add(push(type: 'placement'));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);

      foreground.add(push());
      await tester.pumpAndSettle();
      expect(find.text('DOSW\nHostels'), findsOneWidget);
      expect(find.text('notice 42'), findsNothing);

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('notice 42'), findsOneWidget);
    });
  });

  testWidgets('the banner goes away by itself', (tester) async {
    await inApp(tester, loggedIn: true, () async {
      service.listen();
      foreground.add(push());
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsOneWidget);

      await tester.pump(const Duration(seconds: 7));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
    });
  });

  testWidgets('an offline tap stays on the screen and shows an error',
      (tester) async {
    await inApp(tester, loggedIn: true, () async {
      online = false;
      service.listen();
      taps.add(push());
      await tester.pumpAndSettle();
      expect(find.text('/'), findsOneWidget);
      expect(find.text('Error!'), findsOneWidget);
    });
  });
}
