import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:math' show Random;

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../endpoints/urls.dart';

/// Identifies this installation to the notifications service. It outlives a
/// logout, so that each install keeps exactly one token on the server.
const String installIdKey = 'pushInstallId';

// The server only sends this install the notifications of this app
const String _appName = 'noticeboard';

// Set until the token that older versions of the app registered is removed
const String _legacyCleanupKey = 'pushLegacyCleanup';

/// Keeps the FCM token the server holds for this install up to date.
///
/// Push is never worth failing a login or a logout over, so none of the public
/// methods throw. A registration that fails is repeated on the next launch.
class PushTokenService {
  PushTokenService({
    http.Client? client,
    Future<String?> Function()? getToken,
    Future<void> Function()? deleteToken,
    Stream<String> Function()? tokenRefreshes,
    this.timeout = const Duration(seconds: 5),
  })  : _client = client ?? http.Client(),
        _getToken = getToken ?? (() => FirebaseMessaging.instance.getToken()),
        _deleteToken =
            deleteToken ?? (() => FirebaseMessaging.instance.deleteToken()),
        _tokenRefreshes =
            tokenRefreshes ?? (() => FirebaseMessaging.instance.onTokenRefresh);

  static final PushTokenService instance = PushTokenService();

  final FlutterSecureStorage _storage = FlutterSecureStorage();
  final http.Client _client;
  final Future<String?> Function() _getToken;
  final Future<void> Function() _deleteToken;
  final Stream<String> Function() _tokenRefreshes;
  final Duration timeout;

  StreamSubscription<String>? _refreshSubscription;
  Future<void> _queue = Future.value();

  /// Registers the current token, now and whenever Firebase replaces it.
  /// Safe to call on every launch: the server overwrites the same entry.
  Future<void> register() {
    return _enqueue('register', () async {
      _refreshSubscription ??= _tokenRefreshes().listen((_) => register());

      // A token can also be replaced while nobody is logged in
      if (await _storage.read(key: 'accessToken') == null) return;

      final String? token = await _getToken().timeout(timeout);
      if (token == null) return;

      await _send('POST', await _installId(), token, expectedStatus: 201);
      await _removeLegacyEntry(token);
    });
  }

  /// Makes the server forget this install. Needs the session, so call it
  /// before the credentials are wiped.
  Future<void> deregister() {
    return _enqueue('deregister', () async {
      final String? installId = await _storage.read(key: installIdKey);
      if (installId == null) return;
      await _send('DELETE', installId, null, expectedStatus: 204);
    });
  }

  /// Invalidates the token itself, so that pushes stop even if the server could
  /// not be told. Call it after the credentials are wiped, or the replacement
  /// token would be registered to the person logging out.
  Future<void> dropToken() {
    return _enqueue('drop', () => _deleteToken().timeout(timeout));
  }

  // One at a time, so that a logout cannot overtake a registration in flight
  Future<void> _enqueue(String name, Future<void> Function() action) {
    return _queue = _queue.then((_) async {
      try {
        await action();
      } catch (e) {
        log('Push token: $name failed: $e');
      }
    });
  }

  Future<String> _installId() async {
    final String? stored = await _storage.read(key: installIdKey);
    if (stored != null) return stored;

    final Random random = Random.secure();
    final String created = List.generate(
        16, (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
    await _storage.write(key: _legacyCleanupKey, value: 'pending');
    await _storage.write(key: installIdKey, value: created);
    return created;
  }

  // Older versions registered the token under itself and never removed it,
  // which would deliver every push twice next to the entry of this install
  Future<void> _removeLegacyEntry(String token) async {
    if (await _storage.read(key: _legacyCleanupKey) == null) return;
    await _send('DELETE', token, null, expectedStatus: 204);
    await _storage.delete(key: _legacyCleanupKey);
  }

  Future<void> _send(String method, String clientIdentifier, String? token,
      {required int expectedStatus}) async {
    final String? accessToken = await _storage.read(key: 'accessToken');
    final http.Request request =
        http.Request(method, Uri.parse(BASE_URL + NOTIFICATION_EP))
          ..headers[AUTHORIZAION_KEY] = '$AUTHORIZATION_PREFIX$accessToken'
          ..headers[CONTENT_TYPE_KEY] = CONTENT_TYPE
          ..body = jsonEncode({
            'client_identifier': clientIdentifier,
            if (token != null) ...{'token': token, 'app': _appName},
          });

    final http.StreamedResponse response =
        await _client.send(request).timeout(timeout);
    await response.stream.drain<void>().timeout(timeout);
    log('Push token: $method answered ${response.statusCode}');
    if (response.statusCode != expectedStatus) {
      throw Exception('expected $expectedStatus');
    }
  }
}
