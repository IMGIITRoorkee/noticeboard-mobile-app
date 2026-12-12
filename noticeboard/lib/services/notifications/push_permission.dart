import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

/// Whether this phone lets the app show notifications.
class PushPermission {
  static const MethodChannel _channel =
      MethodChannel('com.img.noticeboard/settings');

  Future<bool> isAllowed() async =>
      _allows(await FirebaseMessaging.instance.getNotificationSettings());

  /// Asks the person, unless they already answered for good.
  Future<bool> request() async =>
      _allows(await FirebaseMessaging.instance.requestPermission());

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
