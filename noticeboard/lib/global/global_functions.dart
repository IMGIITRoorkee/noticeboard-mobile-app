import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:form_builder_validators/form_builder_validators.dart';
import 'package:noticeboard/global/global_constants.dart';
import 'package:noticeboard/styles/app_colors.dart';
import 'package:shimmer/shimmer.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

Icon bookMarkIconDecider(bool isBookmarked) {
  if (!isBookmarked)
    return Icon(
      Icons.bookmark_border,
      color: Color(0xFFF8C384),
      size: 25.0,
    );
  return Icon(
    Icons.bookmark,
    color: Color(0xFFF8C384),
    size: 25.0,
  );
}

String bookMarkTextDecider(bool isBookmarked) {
  if (!isBookmarked) return 'Bookmark';
  return 'Unmark Notice';
}

Container buildShimmerList(BuildContext context, int notices) {
  double width = MediaQuery.of(context).size.width;
  return Container(
    height: 80.0,
    child: ListView.builder(
        itemCount: notices,
        itemBuilder: (context, index) {
          return Shimmer.fromColors(
            baseColor: context.colors.shimmerBase,
            highlightColor: context.colors.shimmerHighlight,
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 19.0, vertical: 20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: width * 0.9,
                    height: 10.0,
                    color: Colors.white,
                  ),
                  SizedBox(
                    height: 10.0,
                  ),
                  Container(
                    width: width * 0.4,
                    height: 10.0,
                    color: Colors.white,
                  ),
                  SizedBox(
                    height: 10.0,
                  ),
                  Container(
                    width: width * 0.9,
                    height: 10.0,
                    color: Colors.white,
                  )
                ],
              ),
            ),
          );
        }),
  );
}

SpinKitFadingCircle spinner() {
  return SpinKitFadingCircle(
    duration: Duration(milliseconds: 1000),
    color: globalBlue,
    size: 35.0,
  );
}

Container buildSearchBar() {
  return Container(
    height: 50.0,
    padding: EdgeInsets.symmetric(vertical: 6.0),
    child: TextField(
      decoration: new InputDecoration(
        suffixIcon: IconButton(
          icon: Icon(Icons.search),
          onPressed: () {},
        ),
        filled: true,
        fillColor: Colors.grey[300],
        hintText: 'Search all notices',
      ),
    ),
  );
}

Widget buildFilterActive(bool filterActive) {
  if (filterActive) {
    return Container(
      margin: EdgeInsets.only(top: 4.0),
      child: Stack(
        children: [
          Icon(
            Icons.filter_list,
            color: Color(0xFF5288da),
            size: 30.0,
          ),
          Align(
            alignment: Alignment.topRight,
            child: CircleAvatar(
              radius: 6.0,
              backgroundColor: Colors.red,
            ),
          )
        ],
      ),
    );
  }
  return Icon(
    Icons.filter_list,
    color: Color(0xFF5288da),
    size: 30.0,
  );
}

Widget buildSearchFilterActive(bool filterActive) {
  if (filterActive) {
    return Container(
      child: Stack(
        children: [
          Icon(
            Icons.filter_list,
            color: Color(0xFF5288da),
            size: 30.0,
          ),
          Align(
            alignment: Alignment.topRight,
            child: CircleAvatar(
              radius: 6.0,
              backgroundColor: Colors.red,
            ),
          )
        ],
      ),
    );
  }
  return Icon(
    Icons.filter_list,
    color: Color(0xFF5288da),
    size: 30.0,
  );
}

Center buildNoResults() {
  return Center(
    child: Container(
        width: 250.0,
        height: 250.0,
        child: buildStateImage('assets/images/no_notices.png')),
  );
}

Center buildErrorWidget(AsyncSnapshot snapshot) => Center(
    child: Container(
        width: 250.0,
        height: 250.0,
        child: buildStateImage('assets/images/error.png')));

// These pictures are grey on white. In the dark theme they are inverted, with
// white ending up as the background of the theme.
Widget buildStateImage(String asset) => Builder(
    builder: (context) => context.isDark
        ? ColorFiltered(
            colorFilter: const ColorFilter.matrix([
              -0.929, 0, 0, 0, 255, //
              0, -0.929, 0, 0, 255, //
              0, 0, -0.929, 0, 255, //
              0, 0, 0, 1, 0, //
            ]),
            child: Image.asset(asset))
        : Image.asset(asset));

Icon screenPopIcon(Color color) {
  return Icon(
    Icons.keyboard_arrow_left,
    color: color,
    size: 35.0,
  );
}

var globalBlue = Color(0xFF5288da);

Widget themeFormTextField(
    String fieldName, String fieldHint, BuildContext context, bool isNumeric,
    {bool isPassword = false}) {
  return Container(
    margin: EdgeInsets.only(bottom: 15.0),
    child: FormBuilderTextField(
      obscureText: isPassword,
      decoration: InputDecoration(
          filled: true,
          fillColor: context.colors.field,
          contentPadding: EdgeInsets.all(8.0),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(5),
            borderSide: BorderSide.none,
          ),
          isCollapsed: true,
          hintText: fieldHint),
      name: fieldName,
      keyboardType: isNumeric ? TextInputType.number : TextInputType.name,
      validator: FormBuilderValidators.required(),
    ),
  );
}

void showGenericError() {
  snackKey.currentState!.showSnackBar(SnackBar(
    content: Text("Error!"),
  ));
}

WebViewWidget webviewFromCreationParams(PlatformWebViewController controller){
  late PlatformWebViewWidgetCreationParams params;
  if (WebViewPlatform.instance is AndroidWebViewPlatform){
    params = AndroidWebViewWidgetCreationParams(
      controller: controller,
      displayWithHybridComposition: true,
    );
  } else {
    params = WebKitWebViewWidgetCreationParams(
      controller: controller,
    );
  }
  final WebViewWidget webViewWidget = WebViewWidget.fromPlatformCreationParams(params: params, ); 
  return webViewWidget;
}
