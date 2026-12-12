import 'package:flutter/material.dart';
import 'package:noticeboard/global/global_functions.dart';
import 'app_colors.dart';

var globalBlueColor = Color(0xFF5288da);

Divider mainFilterDivider(BuildContext context) => Divider(
  color: context.colors.divider,
  height: 10.0,
  thickness: 0.2,
);

Divider filterDivider(BuildContext context) => Divider(
  thickness: 0.2,
  height: 7.0,
  color: context.colors.divider,
);

Divider categoryDivider(BuildContext context) => Divider(
  color: context.colors.divider,
  height: 20.0,
  thickness: 0.2,
);

CircleAvatar selectedCategoryIndicator = CircleAvatar(
  radius: 5.0,
  backgroundColor: globalBlueColor,
);

Text clearAllHeading = Text(
  'Clear all',
  style: TextStyle(
    fontSize: 12.0,
    fontWeight: FontWeight.w400,
    color: globalBlueColor,
  ),
);

Text selectFiltersHeading = Text('Select Filters',
    style: TextStyle(fontWeight: FontWeight.w400, fontSize: 16.0));

Text resetDate =
    Text('Reset Date filter', style: TextStyle(color: Colors.grey[500]));

Text dateHeading = Text(
  'Date',
  style: TextStyle(fontSize: 14),
);

TextStyle dateTxtStyle = TextStyle(color: globalBlueColor);

TextStyle applyBtnTxtStyle =
    TextStyle(color: Colors.white, fontSize: 16.0, fontWeight: FontWeight.w400);

Center buildApplyContainer() {
  return Center(
    child: Text(
      'Apply',
      style: applyBtnTxtStyle,
    ),
  );
}

Center buildLoadingFilters() {
  return Center(
    child: spinner(),
  );
}
