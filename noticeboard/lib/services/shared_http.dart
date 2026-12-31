import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

// Drop-in for package:http whose get() keeps its connection open.
export 'package:http/http.dart' hide get;

// Shorter than the server's 65s, so the app lets go first.
http.Client getClient = // replaced in tests
    IOClient(HttpClient()..idleTimeout = const Duration(seconds: 30));

Future<http.Response> get(Uri url, {Map<String, String>? headers}) async {
  try {
    return await getClient.get(url, headers: headers);
  } on http.ClientException {
    // The kept connection may have died; try once on a new one.
    return http.get(url, headers: headers);
  }
}
