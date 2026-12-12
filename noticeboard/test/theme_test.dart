import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noticeboard/global/theme_controller.dart';
import 'package:noticeboard/screens/theme_picker.dart';
import 'package:noticeboard/services/auth/auth_service.dart';
import 'package:noticeboard/styles/app_colors.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('follows the phone until a theme is chosen, then remembers it',
      () async {
    final controller = ThemeController();
    await controller.load();
    expect(controller.value, ThemeMode.system);

    await controller.choose(ThemeMode.dark);
    final relaunched = ThemeController();
    await relaunched.load();
    expect(relaunched.value, ThemeMode.dark);
  });

  test('the choice survives a logout, the session does not', () async {
    const storage = FlutterSecureStorage();
    await ThemeController().choose(ThemeMode.dark);
    await storage.write(key: 'refreshToken', value: 'r');

    await AuthService().clearSession();
    expect(await storage.readAll(), {themeModeKey: 'dark'});
  });

  testWidgets('choosing dark repaints the open screen', (tester) async {
    ThemeController.instance.value = ThemeMode.light;
    await tester.pumpWidget(ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeController.instance,
      builder: (context, mode, _) => MaterialApp(
        theme: appTheme(Brightness.light),
        darkTheme: appTheme(Brightness.dark),
        themeMode: mode,
        home: Builder(
          builder: (context) => Scaffold(
            body: Container(
              key: const Key('page'),
              color: context.colors.background,
              child: TextButton(
                onPressed: () => showThemePicker(context),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    ));
    Color? page() =>
        tester.widget<Container>(find.byKey(const Key('page'))).color;
    expect(page(), AppColors.light.background);

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(page(), AppColors.dark.background);
    expect(find.text('Same as phone'), findsNothing);
  });
}
