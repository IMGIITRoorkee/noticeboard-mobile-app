import 'package:flutter/material.dart';

var globalBlueColor = Color(0xFF5288da);
var globalWhiteColor = Colors.white;

BottomNavigationBarItem instituteNoticesBottomItem = BottomNavigationBarItem(
  icon: Icon(Icons.account_balance),
  label: 'Institute Notices',
);

BottomNavigationBarItem placementInternshipBottomItem = BottomNavigationBarItem(
  icon: Icon(Icons.school),
  label: 'Placements',
);

BottomNavigationBarItem notificationSettingsBottomItem =
    BottomNavigationBarItem(
  icon: Icon(Icons.notifications),
  label: 'Notifications',
);

TextStyle fixedBottomItemTextStyle = TextStyle(
  color: Color(0xFFffffff),
  fontSize: 12.0,
);
