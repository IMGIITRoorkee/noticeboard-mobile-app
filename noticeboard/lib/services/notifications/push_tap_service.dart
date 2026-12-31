import 'dart:async';
import 'dart:developer';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

import '../../global/global_constants.dart';
import '../auth/auth_service.dart';
import '../deep_link/deep_link_service.dart';

/// Opens the notice of a push when it is tapped, the same way as a link to it.
class PushTapService {
  PushTapService({
    Future<RemoteMessage?> Function()? initialMessage,
    Stream<RemoteMessage> Function()? taps,
    Stream<RemoteMessage> Function()? foregroundMessages,
  })  : _initialMessage = initialMessage ??
            (() => FirebaseMessaging.instance.getInitialMessage()),
        _taps = taps ?? (() => FirebaseMessaging.onMessageOpenedApp),
        _foregroundMessages =
            foregroundMessages ?? (() => FirebaseMessaging.onMessage);

  static final PushTapService instance = PushTapService();

  final Future<RemoteMessage?> Function() _initialMessage;
  final Stream<RemoteMessage> Function() _taps;
  final Stream<RemoteMessage> Function() _foregroundMessages;

  StreamSubscription<RemoteMessage>? _tapSubscription;
  StreamSubscription<RemoteMessage>? _foregroundSubscription;

  /// Notice id from the push whose tap launched the app.
  Future<String?> initialNoticeId() async {
    try {
      final RemoteMessage? message = await _initialMessage();
      // Paused until listen(), so that a tap during a slow launch is not lost
      _tapSubscription ??= _listenToTaps()..pause();
      return message == null ? null : noticeIdFromData(message.data);
    } catch (e) {
      log('Push tap: could not read the launching push: $e');
      return null;
    }
  }

  /// Pushes tapped or received while the app is running.
  void listen() {
    _tapSubscription ??= _listenToTaps();
    _tapSubscription!.resume();
    _foregroundSubscription ??= _foregroundMessages().listen(_showBanner);
  }

  StreamSubscription<RemoteMessage> _listenToTaps() =>
      _taps().listen((message) async {
        final String? id = noticeIdFromData(message.data);
        if (id != null) await DeepLinkService.openWhileRunning(id);
      });

  Future<void> cancel() async {
    await _tapSubscription?.cancel();
    await _foregroundSubscription?.cancel();
  }

  /// Null for anything but a notice: other Channel i apps push to the same
  /// people, and their pushes can reach this app too.
  static String? noticeIdFromData(Map<String, dynamic> data) {
    if (data['type'] != 'noticeboard_notice') return null;
    final String id = '${data['noticeId']}';
    return int.tryParse(id) == null ? null : id;
  }

  // The system shows no notification while the app is open
  Future<void> _showBanner(RemoteMessage message) async {
    final String? id = noticeIdFromData(message.data);
    if (id == null) return;
    final refreshToken = await AuthService().fetchRefreshToken();
    if (refreshToken.refreshToken == null) return;

    final String authority = message.notification?.title ?? 'New notice';
    final String title = message.notification?.body ?? '';
    snackKey.currentState?.showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 6),
      persist: false, // an action would otherwise keep it on the screen
      content: Text(
        title.isEmpty ? authority : '$authority\n$title',
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
      ),
      action: SnackBarAction(
        label: 'Open',
        onPressed: () => DeepLinkService.openWhileRunning(id),
      ),
    ));
  }
}
