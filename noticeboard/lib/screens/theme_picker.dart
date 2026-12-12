import 'package:flutter/material.dart';

import '../global/global_functions.dart';
import '../global/theme_controller.dart';
import '../styles/app_colors.dart';

const Map<ThemeMode, String> _labels = {
  ThemeMode.system: 'Same as phone',
  ThemeMode.light: 'Light',
  ThemeMode.dark: 'Dark',
};

void showThemePicker(BuildContext context) {
  showModalBottomSheet(
    context: context,
    backgroundColor: context.colors.menu,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final MapEntry<ThemeMode, String> option in _labels.entries)
            ListTile(
              title: Text(option.value),
              trailing: ThemeController.instance.value == option.key
                  ? Icon(Icons.check, color: globalBlue)
                  : null,
              onTap: () {
                ThemeController.instance.choose(option.key);
                Navigator.pop(context);
              },
            ),
        ],
      ),
    ),
  );
}
