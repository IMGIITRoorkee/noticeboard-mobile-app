import 'package:flutter/material.dart';

var globalLightBlueColor = Color(0xFFedf4ff);
var globalWhiteColor = Colors.white;
var globalBlueColor = Color(0xFF5288da);

Text authoritySettingsHeading = Text(
  'Notification settings',
  style: TextStyle(
      fontSize: 18.0, fontWeight: FontWeight.w700, color: globalBlueColor),
);

InputDecoration searchAuthoritiesDecoration = InputDecoration(
  prefixIcon: Icon(Icons.search, color: globalBlueColor),
  filled: true,
  fillColor: globalLightBlueColor,
  isDense: true,
  hintText: 'Search authorities',
  border: OutlineInputBorder(
    borderRadius: BorderRadius.circular(5.0),
    borderSide: BorderSide.none,
  ),
);

TextStyle groupTxtStyle = TextStyle(
    fontSize: 15.0, color: Color(0xFF444444), fontWeight: FontWeight.w700);

TextStyle groupCountTxtStyle =
    TextStyle(fontSize: 12.0, color: Color(0xFF444444));

TextStyle authorityTxtStyle = TextStyle(fontSize: 14.0);
