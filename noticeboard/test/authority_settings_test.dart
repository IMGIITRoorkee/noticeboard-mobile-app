import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:noticeboard/bloc/authority_settings_bloc.dart';
import 'package:noticeboard/bloc/profile_bloc.dart';
import 'package:noticeboard/enum/profile_enum.dart';
import 'package:noticeboard/global/global_constants.dart';
import 'package:noticeboard/routes/routing_constants.dart';
import 'package:noticeboard/screens/authority_settings.dart';
import 'package:noticeboard/services/notifications/push_permission.dart';
import 'package:noticeboard/services/shared_http.dart' show getClient;

class FakePermission extends PushPermission {
  bool allowed = true;
  bool answer = true;
  int requests = 0;
  int settingsOpened = 0;

  @override
  Future<bool> isAllowed() async => allowed;

  @override
  Future<bool> request() async {
    requests++;
    return allowed = answer;
  }

  @override
  Future<void> openSystemSettings() async => settingsOpened++;
}

/// Answers like the categories and notifications services.
class FakeServer {
  final Map<String, List<String>> groups = {
    'noticeboard__bhawans': ['azad', 'cautley', 'ganga'],
    'noticeboard__departments': ['ce', 'cse'],
  };
  Set<String> on = {};
  List<Map> saves = [];
  int saveStatus = 201;
  Completer<void>? gate;
  Completer<void>? loadGate;
  String validToken = 'access';

  Map node(String slug, String name, bool subscribed, [List? children]) => {
        'slug': slug,
        'name': name,
        'subscribed': subscribed,
        if (children != null) 'subcategories': children,
      };

  Future<http.Response> call(http.Request request) async {
    if (request.url.path.endsWith('token_auth/refresh/')) {
      return http.Response(jsonEncode({'access': validToken}), 200);
    }
    if (request.headers['Authorization'] != 'Bearer $validToken') {
      return http.Response('', 401);
    }
    if (request.method == 'GET') {
      final Set<String> on = {...this.on};
      await loadGate?.future;
      // The noticeboard is not on the first page
      if (request.url.queryParameters['page'] == '1') {
        return http.Response(
            jsonEncode({
              'next': 'page 2',
              'results': [node('lectures', 'Lectures', true)]
            }),
            200);
      }
      return http.Response(
          jsonEncode({
            'next': null,
            'results': [
              node('noticeboard', 'Noticeboard', false, [
                for (final group in groups.entries)
                  node(group.key, group.key.split('__').last,
                      group.value.every(on.contains), [
                    for (final slug in group.value)
                      node(slug, 'Name of $slug', on.contains(slug))
                  ])
              ])
            ]
          }),
          200);
    }

    final Map body = jsonDecode(request.body);
    saves.add(body);
    await gate?.future;
    if (saveStatus != 201) return http.Response('', saveStatus);
    final List given = [...body['save'], ...body['drop']];
    // GetSubscription needs the root, and raises a KeyError on a missing node
    for (final slug in [
      'noticeboard',
      ...groups.keys,
      ...groups.values.expand((slugs) => slugs)
    ]) {
      if (!given.contains(slug)) return http.Response('KeyError', 500);
    }
    on = groups.values
        .expand((slugs) => slugs)
        .where(body['save'].contains)
        .toSet();
    return http.Response('{"success": true}', 201);
  }
}

void main() {
  late FakeServer server;
  late FakePermission permission;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues(
        {'accessToken': 'access', 'refreshToken': 'r'});
    server = FakeServer();
    getClient = MockClient(server.call);
    permission = FakePermission();
  });

  Future<void> open(WidgetTester tester, Future<void> Function() body) =>
      http.runWithClient(() async {
        await tester.pumpWidget(MaterialApp(
          scaffoldMessengerKey: snackKey,
          home: AuthoritySettings(
            key: UniqueKey(),
            bloc: AuthoritySettingsBloc(
              permission: permission,
              onSaveFailed: () => snackKey.currentState!.showSnackBar(
                  const SnackBar(content: Text('not saved'))),
            ),
          ),
        ));
        await tester.pumpAndSettle();
        await body();
      }, () => MockClient(server.call));

  Finder switchOf(String slug) => find.descendant(
      of: find.byKey(ValueKey(slug)), matching: find.byType(Switch));
  bool isOn(WidgetTester tester, String slug) =>
      tester.widget<Switch>(switchOf(slug)).value;
  Future<void> flip(WidgetTester tester, String slug) async {
    await tester.tap(switchOf(slug));
    await tester.pumpAndSettle();
  }

  testWidgets('the profile menu opens it, and back returns there',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      navigatorKey: navigatorKey,
      home: const Text('profile'),
      onGenerateRoute: (settings) => MaterialPageRoute(
          builder: (_) => settings.name == authoritySettingsRoute
              ? AuthoritySettings(
                  bloc: AuthoritySettingsBloc(
                      permission: permission, onSaveFailed: () {}))
              : Text(settings.name!)),
    ));
    await http.runWithClient(() async {
      ProfileBloc().eventSink.add(ProfileEvents.notificationSettingsEvent);
      await tester.pumpAndSettle();
      expect(find.text('Notification settings'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.keyboard_arrow_left));
      await tester.pumpAndSettle();
      expect(find.text('profile'), findsOneWidget);
    }, () => MockClient(server.call));
  });

  testWidgets('switching one authority on saves the whole tree',
      (tester) async {
    await open(tester, () async {
      await tester.tap(find.text('bhawans'));
      await tester.pumpAndSettle();
      await flip(tester, 'azad');

      expect(isOn(tester, 'azad'), isTrue);
      expect(isOn(tester, 'cautley'), isFalse);
      expect(isOn(tester, 'noticeboard__bhawans'), isFalse);
      expect(find.text('1 of 3 on'), findsOneWidget);
      expect(server.on, {'azad'});
      expect(server.saves.single['save'], ['azad']);
    });
  });

  testWidgets('a group switch covers every authority, and reads back on',
      (tester) async {
    await open(tester, () => flip(tester, 'noticeboard__bhawans'));
    expect(server.on, {'azad', 'cautley', 'ganga'});

    await open(tester, () async {
      expect(isOn(tester, 'noticeboard__bhawans'), isTrue);
      expect(isOn(tester, 'noticeboard__departments'), isFalse);
      await flip(tester, 'noticeboard__bhawans');
      expect(server.on, isEmpty);
    });
  });

  testWidgets('a failed save puts the switch back and says so',
      (tester) async {
    server.saveStatus = 500;
    await open(tester, () async {
      await flip(tester, 'noticeboard__departments');
      expect(isOn(tester, 'noticeboard__departments'), isFalse);
      expect(find.text('not saved'), findsOneWidget);
    });
  });

  testWidgets('a switch flipped while a failed save is looked up is not lost',
      (tester) async {
    await open(tester, () async {
      await tester.tap(find.text('bhawans'));
      await tester.pumpAndSettle();
      server
        ..saveStatus = 500
        ..loadGate = Completer<void>();
      await flip(tester, 'azad');
      expect(find.text('not saved'), findsOneWidget);

      server.saveStatus = 201;
      await flip(tester, 'cautley');
      server.loadGate!.complete();
      await tester.pumpAndSettle();
      expect(server.on, {'cautley'});
      expect(isOn(tester, 'cautley'), isTrue);
      expect(isOn(tester, 'azad'), isFalse);
    });
  });

  testWidgets('switches flipped during a save go out together afterwards',
      (tester) async {
    await open(tester, () async {
      server.gate = Completer<void>();
      await tester.tap(find.text('bhawans'));
      await tester.pumpAndSettle();
      await flip(tester, 'azad');
      await flip(tester, 'cautley');
      await flip(tester, 'ganga');
      await flip(tester, 'azad');
      expect(server.saves, hasLength(1));

      server.gate!.complete();
      await tester.pumpAndSettle();
      expect(server.saves, hasLength(2));
      expect(server.on, {'cautley', 'ganga'});
    });
  });

  testWidgets('asks for permission on the first switch, and stays off if '
      'refused', (tester) async {
    permission
      ..allowed = false
      ..answer = false;
    await open(tester, () async {
      expect(find.text('Turn on'), findsNothing);
      await flip(tester, 'noticeboard__bhawans');

      expect(permission.requests, 1);
      expect(isOn(tester, 'noticeboard__bhawans'), isFalse);
      expect(server.saves, isEmpty);

      await tester.tap(find.text('Turn on'));
      expect(permission.settingsOpened, 1);

      // Allowed in system settings, then back to the app
      permission.allowed = true;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('Turn on'), findsNothing);
    });
  });

  testWidgets('warns when switches are on but this phone is blocked, and can '
      'still switch off', (tester) async {
    server.on = {'ce'};
    permission
      ..allowed = false
      ..answer = false;
    await open(tester, () async {
      expect(find.text('Turn on'), findsOneWidget);
      await tester.tap(find.text('departments'));
      await tester.pumpAndSettle();
      await flip(tester, 'ce');
      expect(server.on, isEmpty);
      expect(permission.requests, 0);
    });
  });

  testWidgets('search finds authorities in closed groups', (tester) async {
    await open(tester, () async {
      await tester.enterText(find.byType(TextField), 'CS');
      await tester.pumpAndSettle();
      expect(find.text('Name of cse'), findsOneWidget);
      expect(find.text('Name of ce'), findsNothing);
      expect(find.byType(Switch), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'nothing');
      await tester.pumpAndSettle();
      expect(find.text('No authority matches your search'), findsOneWidget);
    });
  });

  testWidgets('renews an expired access token', (tester) async {
    server.validToken = 'renewed';
    await open(tester, () async {
      expect(find.text('bhawans'), findsOneWidget);
    });
  });

  testWidgets('offers to try again when loading fails', (tester) async {
    getClient = MockClient((_) async => http.Response('', 500));
    await tester.pumpWidget(MaterialApp(
        home: AuthoritySettings(
            bloc: AuthoritySettingsBloc(
                permission: permission, onSaveFailed: () {}))));
    await tester.pumpAndSettle();
    expect(find.text('Try again'), findsOneWidget);
  });
}
