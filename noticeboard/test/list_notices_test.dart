import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:noticeboard/enum/dynamic_fetch_enum.dart';
import 'package:noticeboard/models/notice_intro.dart';
import 'package:noticeboard/screens/list_notices.dart';
import 'package:noticeboard/services/shared_http.dart' show getClient;

void main() {
  testWidgets('home shows its notices without loading the category list',
      (tester) async {
    FlutterSecureStorage.setMockInitialValues({'accessToken': 't'});
    final paths = <String>[];
    getClient = MockClient((request) async {
      paths.add(request.url.path);
      return http.Response(
          jsonEncode({
            'next': null,
            'results': [
              {
                'id': 1,
                'title': 'Hostel notice',
                'datetimeModified': '2026-12-01T00:00:00Z',
                'banner': {'name': 'b'},
                'read': false,
                'starred': false
              }
            ]
          }),
          200);
    });

    await tester.pumpWidget(MaterialApp(
        home: ListNotices(
            listNoticeMetaData: ListNoticeMetaData(
                appBarLabel: 'Institute Notices',
                dynamicFetch: DynamicFetch.fetchInstituteNotices,
                noFilters: false,
                isSearch: false))));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Institute Notices'), findsOneWidget);
    expect(find.text('Hostel notice'), findsOneWidget);
    expect(paths, contains('/api/noticeboard/institute_notices/'));
    expect(paths, isNot(contains('/api/noticeboard/filter_list/')));
  });
}
