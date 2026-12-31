import 'dart:async';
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
import 'package:noticeboard/routes/routing_constants.dart';
import 'package:noticeboard/services/auth/auth_repository.dart';
import 'package:noticeboard/services/auth/auth_service.dart';
import 'package:noticeboard/services/deep_link/deep_link_service.dart';
import 'package:noticeboard/services/shared_http.dart' show getClient;

void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  late bool allowed;
  late bool follows;
  late int asked;
  late int treeStatus;
  late int treeRequests;
  Completer<void>? treeGate;

  final api = MockClient((request) async {
    final path = request.url.path;
    if (path.endsWith('token_auth/obtain_pair/')) {
      return http.Response('{"refresh": "r"}', 200);
    }
    if (path.endsWith('token_auth/refresh/')) {
      return http.Response('{"access": "a"}', 200);
    }
    if (path.endsWith('who_am_i/')) {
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
    }
    if (path.endsWith('subscription_tree/')) {
      treeRequests++;
      await treeGate?.future;
      return http.Response(
          jsonEncode({
            'next': null,
            'results': [
              {
                'slug': 'noticeboard',
                'name': 'Noticeboard',
                'subscribed': false,
                'subcategories': [
                  {'slug': 'azad', 'name': 'Azad', 'subscribed': false},
                  {'slug': 'ganga', 'name': 'Ganga', 'subscribed': follows},
                ]
              }
            ]
          }),
          treeStatus);
    }
    return http.Response('{}', request.method == 'DELETE' ? 204 : 201);
  });

  setUpAll(() async {
    getClient = api;
    setupFirebaseCoreMocks();
    await Firebase.initializeApp();
    // Android 13 answers the same for "refused" and "never asked"
    messenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/firebase_messaging'),
        (call) async {
      if (call.method == 'Messaging#requestPermission') asked++;
      if (call.method == 'Messaging#getToken') return {'token': 't'};
      return {'authorizationStatus': allowed ? 1 : 0};
    });
  });

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({'refreshToken': 'r'});
    DeepLinkService.pendingNoticeId = null;
    allowed = false;
    follows = true;
    asked = 0;
    treeStatus = 200;
    treeRequests = 0;
    treeGate = null;
  });

  Future<void> showApp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox()); // drops the screens of last time
    await tester.pumpWidget(MaterialApp(
      navigatorKey: navigatorKey,
      scaffoldMessengerKey: snackKey,
      home: const Text('start'),
      onGenerateRoute: (settings) => MaterialPageRoute(
          builder: (_) => Scaffold(body: Text(settings.name!))),
    ));
  }

  Future<void> launch(WidgetTester tester) async {
    await showApp(tester);
    bool launched = false;
    unawaited(AuthRepository()
        .checkIfAlreadySignedIn()
        .then((_) => launched = true));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(launched, isTrue);
    expect(find.text(bottomNavigationRoute), findsOneWidget);
  }

  Future<void> logIn(WidgetTester tester) async {
    await showApp(tester);
    await AuthRepository().signInWithUsernamePassword(
        username: 'u',
        password: 'p',
        context: tester.element(find.text('start')));
    await tester.pumpAndSettle();
    expect(find.text(bottomNavigationRoute), findsOneWidget);
  }

  testWidgets(
      'someone who already follows an authority is asked once',
      (tester) => http.runWithClient(() async {
            await launch(tester);
            expect(asked, 1);

            await launch(tester);
            expect(asked, 1);
            expect(treeRequests, 1);
          }, () => api));

  testWidgets(
      'the next person to log in is asked too',
      (tester) => http.runWithClient(() async {
            await logIn(tester);
            expect(asked, 1);

            await AuthService().clearSession();
            await logIn(tester);
            expect(asked, 2);
          }, () => api));

  testWidgets(
      'nobody is asked who follows nothing or already allows notifications',
      (tester) => http.runWithClient(() async {
            follows = false;
            await launch(tester);
            allowed = follows = true;
            await launch(tester);
            expect(asked, 0);
          }, () => api));

  testWidgets(
      'a slow or failing server does not hold up the launch',
      (tester) => http.runWithClient(() async {
            treeGate = Completer<void>();
            await launch(tester);
            expect(asked, 0);

            treeStatus = 500;
            treeGate!.complete();
            await tester.pumpAndSettle();
            expect(asked, 0);

            treeStatus = 200;
            await launch(tester);
            expect(asked, 1);
          }, () => api));
}
