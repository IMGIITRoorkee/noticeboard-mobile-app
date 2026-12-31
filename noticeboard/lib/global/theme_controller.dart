import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

const String themeModeKey = 'themeMode';

/// The theme the person chose, or the phone's until they choose one.
class ThemeController extends ValueNotifier<ThemeMode> {
  ThemeController() : super(ThemeMode.system);

  static final ThemeController instance = ThemeController();

  final FlutterSecureStorage _storage = FlutterSecureStorage();

  Future<void> load() async {
    try {
      final String? name = await _storage.read(key: themeModeKey);
      value = ThemeMode.values
          .firstWhere((mode) => mode.name == name, orElse: () => value);
    } catch (e) {
      log('Theme: could not read the choice: $e');
    }
  }

  Future<void> choose(ThemeMode mode) async {
    value = mode;
    await _storage.write(key: themeModeKey, value: mode.name);
  }
}
