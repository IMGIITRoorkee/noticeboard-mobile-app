import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:noticeboard/global/global_constants.dart';
import 'package:noticeboard/models/notice_detail_route_arguments.dart';
import 'package:noticeboard/routes/routing_constants.dart';
import 'package:noticeboard/screens/launching.dart';
import 'package:noticeboard/services/auth/auth_repository.dart';
import 'package:noticeboard/services/deep_link/deep_link_service.dart';
import 'package:noticeboard/services/shared_http.dart' show getClient;

const _link = 'https://channeli.in/noticeboard/notice/';
const _linkEvents = 'com.llfbandit.app_links/events';

void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  String? launchLink;
  Map<String, dynamic>? launchPush;
  late bool sessionExpired;

  final api = MockClient((request) async {
    final path = request.url.path;
    if (path.endsWith('token_auth/obtain_pair/'))
      return http.Response('{"refresh": "r"}', 200);
    if (path.endsWith('token_auth/refresh/'))
      return http.Response('{"access": "a"}', sessionExpired ? 401 : 200);
    if (path.endsWith('who_am_i/'))
      return http.Response(
          jsonEncode({
            'fullName': 'n',
            'roles': [
              {
                'data': {
                  'currentYear': 1,
                  'branch': {
                    'name': 'b',
                    'degree': {'name': 'd'}
                  }
                }
              }
            ]
          }),
          200);
    if (path.contains('api/noticeboard/new/'))
      return http.Response(
          jsonEncode({
            'id': int.parse(request.url.pathSegments[3]),
            'title': 't',
            'content': '',
            'datetimeModified': '2026-12-01T00:00:00Z',
            'banner': {'name': 'b'},
            'read': false,
            'starred': false
          }),
          200);
    return http.Response('{}', request.method == 'DELETE' ? 204 : 201);
  });

  // The real launcher, with a label in place of every other screen.
  Future<void> launch(WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(
      navigatorKey: navigatorKey,
      scaffoldMessengerKey: snackKey,
      initialRoute: launchingRoute,
      onGenerateInitialRoutes: (_) =>
          [MaterialPageRoute(builder: (_) => Launcher())],
      onGenerateRoute: (settings) {
        final args = settings.arguments;
        return MaterialPageRoute(
            builder: (_) => Scaffold(
                body: Text(args is NoticeDetailArgument
                    ? 'notice ${args.noticeIntro.id}'
                    : settings.name!)));
      },
    ));
    await tester.pump(const Duration(milliseconds: 100));
    expect(navigatorKey.currentState!.canPop(), isTrue,
        reason: 'the launch screen has no fixed wait');
    await tester.pumpAndSettle();
  }

  Future<void> logIn(WidgetTester tester) async {
    sessionExpired = false;
    await AuthRepository().signInWithUsernamePassword(
        username: 'u',
        password: 'p',
        context: tester.element(find.text(loginRoute)));
    await tester.pumpAndSettle();
  }

  setUpAll(() async {
    getClient = api;
    setupFirebaseCoreMocks();
    await Firebase.initializeApp();
    messenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/firebase_messaging'),
        (call) async => call.method == 'Messaging#getInitialMessage'
            ? launchPush
            : {'token': 't'});
    messenger.setMockMethodCallHandler(
        const MethodChannel('com.llfbandit.app_links/messages'),
        (_) async => launchLink);
    messenger.setMockMethodCallHandler(
        const MethodChannel(_linkEvents), (_) async => null);
  });

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    launchLink = null;
    launchPush = null;
    sessionExpired = false;
    DeepLinkService.pendingNoticeId = null;
  });

  // First, as the app's one link listener only runs inside the test that starts it.
  testWidgets(
      'a link tapped on the login screen opens after login',
      (tester) => http.runWithClient(() async {
            await launch(tester);
            messenger.handlePlatformMessage(
                _linkEvents,
                const StandardMethodCodec().encodeSuccessEnvelope('${_link}8'),
                null);
            await tester.pumpAndSettle();
            expect(find.text(loginRoute), findsOneWidget);

            await logIn(tester);
            expect(find.text('notice 8'), findsOneWidget);
          }, () => api));

  testWidgets(
      'a link that launched the app opens after login',
      (tester) => http.runWithClient(() async {
            launchLink = '${_link}7';
            await launch(tester);
            expect(find.text(loginRoute), findsOneWidget);

            await logIn(tester);
            expect(find.text('notice 7'), findsOneWidget);

            navigatorKey.currentState!.pop();
            await tester.pumpAndSettle();
            expect(find.text(bottomNavigationRoute), findsOneWidget);
          }, () => api));

  testWidgets(
      'a link survives an expired session',
      (tester) => http.runWithClient(() async {
            FlutterSecureStorage.setMockInitialValues(
                {'refreshToken': 'old', 'accessToken': 'old'});
            launchLink = '${_link}9';
            sessionExpired = true;
            await launch(tester);
            expect(find.text(loginRoute), findsOneWidget);

            await logIn(tester);
            expect(find.text('notice 9'), findsOneWidget);
          }, () => api));

  testWidgets(
      'a link opens only once',
      (tester) => http.runWithClient(() async {
            launchLink = '${_link}7';
            await launch(tester);
            await logIn(tester);
            navigatorKey.currentState!.pushNamed(loginRoute);
            await tester.pumpAndSettle();

            await logIn(tester);
            expect(find.text(bottomNavigationRoute), findsOneWidget);
          }, () => api));

  testWidgets(
      'a logged in user goes straight to the notice',
      (tester) => http.runWithClient(() async {
            FlutterSecureStorage.setMockInitialValues({'refreshToken': 'r'});
            launchLink = '${_link}7';
            await launch(tester);
            expect(find.text('notice 7'), findsOneWidget);
          }, () => api));

  testWidgets(
      'a push that launched the app opens its notice',
      (tester) => http.runWithClient(() async {
            FlutterSecureStorage.setMockInitialValues({'refreshToken': 'r'});
            launchPush = {
              'data': {'type': 'noticeboard_notice', 'noticeId': '6'}
            };
            await launch(tester);
            expect(find.text('notice 6'), findsOneWidget);
          }, () => api));
}
