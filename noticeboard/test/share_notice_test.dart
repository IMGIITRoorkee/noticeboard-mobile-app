import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noticeboard/bloc/notice_content_bloc.dart';
import 'package:noticeboard/enum/notice_content_enum.dart';
import 'package:noticeboard/models/notice_intro.dart';

void main() {
  test('a shared notice carries its title and link', () async {
    String? shared;
    TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('dev.fluttercommunity.plus/share'),
          (call) async {
            shared = call.arguments['text'];
            return '';
          },
        );

    final bloc = NoticeContentBloc()
      ..noticeIntro = NoticeIntro(id: 8, title: 'Hostel allotment');
    bloc.eventSink.add(NoticeContentEvents.shareNotice);
    await pumpEventQueue();

    expect(
      shared,
      'Hostel allotment\nhttps://channeli.in/noticeboard/notice/8',
    );
  });
}
