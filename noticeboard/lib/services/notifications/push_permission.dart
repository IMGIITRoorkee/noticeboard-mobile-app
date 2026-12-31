import 'dart:developer';
import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../repository/authority_settings_repository.dart';

// Android gives the same answer for "refused" and "never asked"
const String _askedKey = 'pushPermissionAsked';

/// Whether this phone lets the app show notifications.
class PushPermission {
  static const MethodChannel _channel =
      MethodChannel('com.img.noticeboard/settings');

  final FlutterSecureStorage _storage = FlutterSecureStorage();

  Future<bool> isAllowed() async =>
      _allows(await FirebaseMessaging.instance.getNotificationSettings());

  /// Asks the person, unless they already answered for good.
  Future<bool> request() async {
    final settings = await FirebaseMessaging.instance.requestPermission();
    await _storage.write(key: _askedKey, value: 'true');
    return _allows(settings);
  }

  /// Asks people who already follow an authority, since the settings screen
  /// only asks when a switch is turned on. Once per login, and never throws.
  Future<void> askFollowersOnce() async {
    try {
      if (await _storage.read(key: _askedKey) != null) return;
      if (await isAllowed()) return;
      final root = await AuthoritySettingsRepository().fetchTree();
      if (root.leaves.any((leaf) => leaf.subscribed)) await request();
    } catch (e) {
      log('Push permission: could not ask: $e');
    }
  }

  Future<void> openSystemSettings() async {
    if (Platform.isAndroid) {
      await _channel.invokeMethod('openNotificationSettings');
    } else {
      await launchUrl(Uri.parse('app-settings:'));
    }
  }

  bool _allows(NotificationSettings settings) =>
      settings.authorizationStatus == AuthorizationStatus.authorized ||
      settings.authorizationStatus == AuthorizationStatus.provisional;
}
