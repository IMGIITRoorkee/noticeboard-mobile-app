import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import './routes/routing_constants.dart';
import './routes/routing.dart';
import 'global/global_constants.dart';
import 'global/theme_controller.dart';
import 'styles/app_colors.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  await ThemeController.instance.load();
  runApp(MyApp());
}

class MyApp extends StatefulWidget {
  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  // This widget is the root of your application.
  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusScopeNode currentScope = FocusScope.of(context);
        if (!currentScope.hasPrimaryFocus && currentScope.hasFocus) {
          FocusManager.instance.primaryFocus!.unfocus();
        }
      },
      child: ValueListenableBuilder<ThemeMode>(
        valueListenable: ThemeController.instance,
        builder: (context, themeMode, child) => MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: appTheme(Brightness.light),
          darkTheme: appTheme(Brightness.dark),
          themeMode: themeMode,
          // Status bar icons on the screens that have no app bar
          builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
            value: context.isDark
                ? SystemUiOverlayStyle.light
                : SystemUiOverlayStyle.dark,
            child: child!,
          ),
          onGenerateRoute: MyRouter.generateRoute,
          onGenerateInitialRoutes: (initialRoute) => [
            MyRouter.generateRoute(
              RouteSettings(name: initialRoute),
            ),
          ],
          initialRoute: launchingRoute,
          scaffoldMessengerKey: snackKey,
          navigatorKey: navigatorKey,
        ),
      ),
    );
  }

  @override
  void dispose() {
    super.dispose();
  }
}
