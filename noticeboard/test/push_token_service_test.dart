import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:noticeboard/services/auth/auth_service.dart';
import 'package:noticeboard/services/notifications/push_token_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const storage = FlutterSecureStorage();

  late List<http.Request> requests;
  late StreamController<String> refreshes;
  late String token;
  late Future<http.Response> Function(http.Request) server;

  PushTokenService build({Future<void> Function()? deleteToken}) {
    return PushTokenService(
      client: MockClient((request) {
        requests.add(request);
        return server(request);
      }),
      getToken: () async => token,
      deleteToken: deleteToken ?? () async {},
      tokenRefreshes: () => refreshes.stream,
      timeout: const Duration(milliseconds: 200),
    );
  }

  List<String> sent() => requests.map((r) => r.method).toList();
  Map body(http.Request request) => jsonDecode(request.body);

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({'accessToken': 'access'});
    requests = [];
    refreshes = StreamController<String>.broadcast();
    token = 'fcm-1';
    server = (r) async => http.Response('{}', r.method == 'POST' ? 201 : 204);
  });

  tearDown(() => refreshes.close());

  test('registers the token under the install id', () async {
    await build().register();

    final installId = await storage.read(key: installIdKey);
    expect(installId, hasLength(32));
    expect(body(requests.first), {
      'client_identifier': installId,
      'token': 'fcm-1',
      'app': 'noticeboard',
    });
    expect(requests.first.headers['Authorization'], 'Bearer access');
  });

  test('removes the entry of older versions once', () async {
    await build().register();
    expect(sent(), ['POST', 'DELETE']);
    expect(body(requests.last), {'client_identifier': 'fcm-1'});

    requests.clear();
    await build().register();
    expect(sent(), ['POST']);
  });

  test('retries removing the older entry if it failed', () async {
    server = (r) async => http.Response('', r.method == 'POST' ? 201 : 500);
    await build().register();
    requests.clear();

    await build().register();
    expect(sent(), ['POST', 'DELETE']);
  });

  test('keeps the install id across launches and logins', () async {
    await build().register();
    final installId = await storage.read(key: installIdKey);

    await AuthService().clearSession();
    expect(await storage.readAll(), {installIdKey: installId});

    await storage.write(key: 'accessToken', value: 'other');
    requests.clear();
    await build().register();
    expect(body(requests.single)['client_identifier'], installId);
  });

  test('registers a refreshed token under the same id', () async {
    final service = build();
    await service.register();
    await service.register();
    requests.clear();

    token = 'fcm-2';
    refreshes.add(token);
    await pumpEventQueue();

    expect(body(requests.single), {
      'client_identifier': await storage.read(key: installIdKey),
      'token': 'fcm-2',
      'app': 'noticeboard',
    });
  });

  test('ignores a refreshed token while logged out', () async {
    final service = build();
    await service.register();
    await AuthService().clearSession();
    requests.clear();

    refreshes.add('fcm-2');
    await pumpEventQueue();
    expect(requests, isEmpty);
  });

  test('never throws, whatever the server does', () async {
    for (final failure in <Future<http.Response> Function(http.Request)>[
      (_) async => http.Response('', 500),
      (_) async => throw http.ClientException('offline'),
      (_) => Completer<http.Response>().future,
    ]) {
      server = failure;
      final service =
          build(deleteToken: () async => throw Exception('offline'));
      await service.register();
      await service.deregister();
      await service.dropToken();
    }
  });

  test('a logout waits for a registration in flight', () async {
    final gate = Completer<void>();
    final finished = <String>[];
    server = (r) async {
      if (r.method == 'POST') await gate.future;
      finished.add(r.method);
      return http.Response('{}', r.method == 'POST' ? 201 : 204);
    };
    final service = build();
    final registration = service.register();
    final logout = service.deregister();
    await pumpEventQueue();
    expect(sent(), ['POST']);

    gate.complete();
    await Future.wait([registration, logout]);
    expect(finished.first, 'POST');
    expect(body(requests.last)['client_identifier'],
        await storage.read(key: installIdKey));
  });
}
