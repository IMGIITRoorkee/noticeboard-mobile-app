import 'dart:async';
import 'package:app_links/app_links.dart';
import '../../bloc/list_notices_bloc.dart';
import '../../global/global_constants.dart';
import '../../global/global_functions.dart';
import '../../models/notice_content.dart';
import '../../models/notice_detail_route_arguments.dart';
import '../../models/notice_intro.dart';
import '../../routes/routing_constants.dart';
import '../api_service/api_service.dart';
import '../auth/auth_service.dart';

// Opens .../noticeboard/notice/<id> links, and the notices of tapped pushes.
class DeepLinkService {
  static StreamSubscription<Uri>? _sub;
  static String? _initialLink;
  static String? pendingNoticeId; // opened once the user is logged in
  static String? _latestId; // a slow reply to an older tap must not replace it

  // Notice id from the link that launched the app.
  static Future<String?> initialNoticeId() async {
    try {
      final Uri? uri = await AppLinks().getInitialLink();
      _initialLink = uri?.toString();
      return uri == null ? null : noticeIdFromUri(uri);
    } on FormatException {
      return null;
    }
  }

  // Links received while running. The stream replays the launch link once; skip it.
  static void listen() {
    if (_sub != null) return;
    _sub = AppLinks().uriLinkStream.listen((Uri uri) async {
      if (_initialLink != null && uri.toString() == _initialLink) {
        _initialLink = null;
        return;
      }
      final String? id = noticeIdFromUri(uri);
      if (id == null) return;
      await openWhileRunning(id);
    }, onError: (err) {
      showGenericError();
    });
  }

  static String? noticeIdFromUri(Uri uri) {
    final List<String> segs =
        uri.pathSegments.where((s) => s.isNotEmpty).toList();
    final int i = segs.indexOf('notice');
    if (i == -1 || i + 1 >= segs.length) return null;
    return int.tryParse(segs[i + 1]) == null ? null : segs[i + 1];
  }

  static Future<void> openWhileRunning(String id) async {
    _latestId = id;
    final AuthService authService = AuthService();
    final refreshToken = await authService.fetchRefreshToken();
    if (refreshToken.refreshToken == null) {
      pendingNoticeId = id;
      return;
    }
    try {
      // The app may have been in the background for longer than the access
      // token lasts, and it is otherwise only renewed on launch
      await authService.initHandle();
    } catch (e) {
      showGenericError();
      return;
    }
    await openNotice(id, goHomeOnError: false);
  }

  // Where a logged in user starts: the notice they followed a link to, or home.
  static Future<void> openPendingOrHome() async {
    final String? id = pendingNoticeId;
    pendingNoticeId = null;
    _latestId = id;
    if (id != null) {
      await openNotice(id, goHomeOnError: true);
    } else {
      navigatorKey.currentState!.pushNamed(bottomNavigationRoute);
    }
  }

  // Puts the notice on top of home, so back lands on home.
  static Future<void> openNotice(String id,
      {required bool goHomeOnError}) async {
    try {
      NoticeContent notice =
          await ApiService().fetchNoticeContent(int.parse(id));
      if (id != _latestId) return;
      NoticeIntro noticeIntro = NoticeIntro(
        id: notice.id,
        title: notice.title,
        dateCreated: notice.dateCreated,
        department: notice.department,
        read: notice.read,
        starred: notice.starred,
      );
      noticeIntro.fromDeepLink = true;
      final ListNoticesBloc listNoticesBloc = ListNoticesBloc();
      listNoticesBloc.markReadSink.add(noticeIntro);
      navigatorKey.currentState!
          .pushNamedAndRemoveUntil(bottomNavigationRoute, (_) => false);
      navigatorKey.currentState!.pushNamed(
        noticeDetailRoute,
        arguments: NoticeDetailArgument(
            noticeIntro, [noticeIntro], listNoticesBloc, false),
      );
    } catch (e) {
      if (id != _latestId) return;
      showGenericError();
      if (goHomeOnError) {
        navigatorKey.currentState!
            .pushNamedAndRemoveUntil(bottomNavigationRoute, (_) => false);
      }
    }
  }
}
