import 'package:flutter/material.dart';
import '../global/global_functions.dart';
import 'app_colors.dart';

var globalBlueColor = Color(0xFF5288da);
var noticeCardColor = Color(0xFFd62727);

Icon searchIcon = Icon(
  Icons.search,
  color: globalBlueColor,
  size: 30.0,
);

Text appHeading = Text(
  'Noticeboard',
  style: TextStyle(
      fontSize: 18, fontWeight: FontWeight.w700, color: Color(0xFF5288da)),
);

Text impNoticesHeading(BuildContext context) => Text(
  'Important Notices',
  style: TextStyle(
      fontSize: 14.0,
      fontWeight: FontWeight.w700,
      color: context.colors.mutedText),
);

TextStyle departmentTxtStyle(BuildContext context) => TextStyle(
  fontSize: 14.0,
  color: context.colors.mutedText,
  fontWeight: FontWeight.w700,
);
TextStyle dateTxtStyle(BuildContext context) => TextStyle(
    fontSize: 12.0,
    color: context.colors.mutedText,
    fontWeight: FontWeight.w400);

TextStyle appLabelTxtStyle(BuildContext context) => TextStyle(
    fontSize: 18.0,
    color: context.colors.text,
    fontWeight: FontWeight.w700);

TextStyle unreadTxtStyle =
    TextStyle(color: Colors.white, fontWeight: FontWeight.w400, fontSize: 12.0);

TextStyle noticeTitleTxtStyle =
    TextStyle(fontSize: 14.0, fontWeight: FontWeight.w700);

Padding buildNoPic() {
  return Padding(
    padding: const EdgeInsets.only(left: 10.0, top: 4.0, bottom: 4.0),
    child: Container(
      child: buildStateImage('assets/images/user1.jpg'),
    ),
  );
}

BoxDecoration contextMenuDecoration = BoxDecoration(
    color: Colors.grey, borderRadius: BorderRadius.all(Radius.circular(15.0)));
