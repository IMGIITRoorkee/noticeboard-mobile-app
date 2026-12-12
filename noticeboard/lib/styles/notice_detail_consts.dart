import 'package:flutter/material.dart';
import '../global/global_functions.dart';

var globalBlueColor = Color(0xFF5288da);

Icon shareIcon = Icon(
  Icons.share,
  size: 25.0,
);

Container buildErrorContainer(AsyncSnapshot snapshot) {
  return Container(
    child: Text(snapshot.error as String),
  );
}

Container buildLoadingWidget() => Container(child: spinner());

SizedBox sizedBox(double height) {
  return SizedBox(
    height: height,
  );
}

// Notices bring their own colours, mostly black text and white tables, so the
// whole notice is inverted instead of restyled. The second turn of the hues
// keeps red red, and pictures are turned back. #ededed inverts to #121212, the
// background of the dark theme.
const String darkNoticeCss = """
            html, body {
              background: #121212;
            }
            .notice {
              background: #ededed;
              color: #000000;
              filter: invert(1) hue-rotate(180deg);
            }
            .notice img, .notice video {
              filter: invert(1) hue-rotate(180deg);
            }
""";
