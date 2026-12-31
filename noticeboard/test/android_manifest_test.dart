import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // app_links opens the notice; Flutter's own handling would then cover it with home.
  test('Flutter does not also handle notice links', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();

    expect(
      manifest,
      contains(
        '<meta-data android:name="flutter_deeplinking_enabled" android:value="false" />',
      ),
    );
  });
}
