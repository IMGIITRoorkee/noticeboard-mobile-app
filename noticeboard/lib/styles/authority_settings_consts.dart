import 'package:flutter/material.dart';
import 'app_colors.dart';

var globalBlueColor = Color(0xFF5288da);

Text authoritySettingsHeading = Text(
  'Notification settings',
  style: TextStyle(
      fontSize: 18.0, fontWeight: FontWeight.w700, color: globalBlueColor),
);

InputDecoration searchAuthoritiesDecoration(BuildContext context) =>
    InputDecoration(
  prefixIcon: Icon(Icons.search, color: globalBlueColor),
  filled: true,
  fillColor: context.colors.tint,
  isDense: true,
  hintText: 'Search authorities',
  border: OutlineInputBorder(
    borderRadius: BorderRadius.circular(5.0),
    borderSide: BorderSide.none,
  ),
);

TextStyle groupTxtStyle(BuildContext context) => TextStyle(
    fontSize: 15.0,
    color: context.colors.mutedText,
    fontWeight: FontWeight.w700);

TextStyle groupCountTxtStyle(BuildContext context) =>
    TextStyle(fontSize: 12.0, color: context.colors.mutedText);

TextStyle authorityTxtStyle = TextStyle(fontSize: 14.0);
