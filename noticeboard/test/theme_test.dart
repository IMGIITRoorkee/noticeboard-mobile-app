import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:noticeboard/enum/dynamic_fetch_enum.dart';
import 'package:noticeboard/global/theme_controller.dart';
import 'package:noticeboard/models/notice_intro.dart';
import 'package:noticeboard/screens/list_notices.dart';
import 'package:noticeboard/screens/theme_picker.dart';
import 'package:noticeboard/services/auth/auth_service.dart';
import 'package:noticeboard/services/shared_http.dart' show getClient;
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

  for (final brightness in Brightness.values) {
    testWidgets('search chips can be read, ${brightness.name}', (tester) async {
      FlutterSecureStorage.setMockInitialValues({'accessToken': 't'});
      getClient = MockClient((request) async => http.Response(
          request.url.path.endsWith('filter_list/')
              ? '[]'
              : '{"next": null, "results": []}',
          200));
      await tester.pumpWidget(MaterialApp(
          theme: appTheme(brightness),
          home: ListNotices(
              listNoticeMetaData: ListNoticeMetaData(
                  appBarLabel: '',
                  dynamicFetch: DynamicFetch.fetchSearchResults,
                  noFilters: false,
                  isSearch: true))));
      await tester.enterText(find.byType(TextField), 'exam');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      // Against the page, as the ratio that accessibility guidelines use
      double contrast(Color? color) {
        final page = tester
            .widget<Scaffold>(find.byType(Scaffold))
            .backgroundColor!
            .computeLuminance();
        final other = color!.computeLuminance();
        return page > other
            ? (page + 0.05) / (other + 0.05)
            : (other + 0.05) / (page + 0.05);
      }

      Color? text(String label) =>
          tester.widget<Text>(find.text(label)).style!.color;
      final double enabled = contrast(text('Date'));
      expect(enabled, greaterThan(4.5));

      // Expired notices have no dates and no sort order
      await tester.tap(find.text('Category'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Expired'));
      await tester.pumpAndSettle();
      expect(contrast(text('Date')), lessThan(enabled / 2));
      final pill = tester.widget<Container>(find
          .ancestor(
              of: find.text('Most relevant'), matching: find.byType(Container))
          .first);
      expect(contrast((pill.decoration as BoxDecoration).color), lessThan(1.5));
    });
  }
}
