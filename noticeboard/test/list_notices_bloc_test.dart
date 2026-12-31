import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:noticeboard/bloc/list_notices_bloc.dart';
import 'package:noticeboard/enum/dynamic_fetch_enum.dart';
import 'package:noticeboard/enum/sort_mode_enum.dart';
import 'package:noticeboard/models/notice_intro.dart';
import 'package:noticeboard/services/shared_http.dart' show getClient;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // By "sort page"; each arrives only when the test sends it.
  late Map<String, Completer<http.Response>> replies;
  late ListNoticesBloc bloc;

  Future<void> settle() => Future.delayed(const Duration(milliseconds: 10));

  Future<void> reply(String request, {int status = 200}) {
    final notice = {
      'id': 1,
      'title': request,
      'datetimeModified': '2026-12-01T00:00:00Z',
      'banner': {'name': 'b'},
      'read': true,
      'starred': false
    };
    replies[request]!.complete(http.Response(
        jsonEncode({
          'next': 'more',
          'results': [notice]
        }),
        status));
    return settle();
  }

  List<String?> titles() =>
      bloc.dynamicNoticeList!.map((notice) => notice!.title).toList();

  Future<void> search() {
    bloc.searchHandler();
    return settle();
  }

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({'accessToken': 't'});
    replies = {};
    getClient = MockClient((request) {
      final query = request.url.queryParameters;
      return (replies['${query['sort']} ${query['page']}'] = Completer())
          .future;
    });
    bloc = ListNoticesBloc()
      ..listNoticeMetaData = ListNoticeMetaData(
          appBarLabel: '',
          dynamicFetch: DynamicFetch.fetchSearchResults,
          noFilters: false,
          isSearch: true)
      ..dynamicFetch = DynamicFetch.fetchSearchResults
      ..searchQuery = 'exam';
  });

  test('a slow reply does not replace the newer list', () async {
    await search();
    bloc.setSortMode(SortMode.date);
    await settle();
    await reply('date 1');
    await reply('relevance 1');
    expect(titles(), ['date 1']);
  });

  test('a slow failure does not replace the newer list', () async {
    final errors = [];
    bloc.listNoticesStream.listen((_) {}, onError: errors.add);
    await search();
    bloc.setSortMode(SortMode.date);
    await settle();
    await reply('date 1');
    await reply('relevance 1', status: 500);
    expect(errors, isEmpty);
    expect(titles(), ['date 1']);
  });

  test('a failure of the newest request is still shown', () async {
    final errors = [];
    bloc.listNoticesStream.listen((_) {}, onError: errors.add);
    await search();
    await reply('relevance 1', status: 500);
    expect(errors, hasLength(1));
  });

  test('a slow next page of the old list does not skip pages of the new one',
      () async {
    await search();
    await reply('relevance 1');
    bloc.loadMore();
    await settle();
    bloc.setSortMode(SortMode.date);
    await settle();
    await reply('date 1');
    bloc.loadMore();
    await settle();
    await reply('relevance 2');
    bloc.loadMore(); // page 2 is still loading, so this must wait
    await settle();
    await reply('date 2');
    expect(titles(), ['date 1', 'date 2']);
    expect(replies.keys, isNot(contains('date 3')));

    bloc.loadMore();
    await settle();
    await reply('date 3');
    expect(titles(), ['date 1', 'date 2', 'date 3']);
  });
}
