import 'dart:convert';

import '../models/authority.dart';
import '../services/auth/auth_service.dart';
import '../services/endpoints/urls.dart';
import '../services/shared_http.dart' as http;

/// Reads and writes the authorities the person gets notifications from.
class AuthoritySettingsRepository {
  static const String _rootSlug = 'noticeboard';
  static const Duration _timeout = Duration(seconds: 30);

  final AuthService _authService = AuthService();

  Future<Authority> fetchTree() async {
    // One root per Channel i app, ten to a page
    for (int page = 1;; page++) {
      final http.Response response = await _send((headers) => http
          .get(Uri.parse(BASE_URL + SUBSCRIPTION_TREE + '$page'),
              headers: headers));
      if (response.statusCode != 200) {
        throw Exception('Subscription tree answered ${response.statusCode}');
      }
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      for (final root in body['results']) {
        if (root['slug'] == _rootSlug) return Authority.fromJSON(root);
      }
      if (body['next'] == null) {
        throw Exception('The noticeboard has no categories');
      }
    }
  }

  /// Subscribes to exactly the given leaves of the tree.
  ///
  /// Every node is sent, not only the ones that changed: the server walks the
  /// whole tree to roll full groups up, and fails on a node it was not given.
  Future<void> save(Authority root, Set<String> subscribed) async {
    final Map<bool, List<String>> slugs = {true: [], false: []};
    for (final Authority node in root.nodes) {
      slugs[node.leaves.every((leaf) => subscribed.contains(leaf.slug))]!
          .add(node.slug);
    }

    final http.Response response = await _send((headers) => http.post(
        Uri.parse(BASE_URL + SUBSCRIPTION_EP),
        headers: headers,
        body: jsonEncode({'save': slugs[true], 'drop': slugs[false]})));
    if (response.statusCode != 201) {
      throw Exception('Saving answered ${response.statusCode}');
    }
  }

  // The access token is otherwise only renewed when the app is launched
  Future<http.Response> _send(
      Future<http.Response> Function(Map<String, String>) request) async {
    http.Response response = await request(await _headers()).timeout(_timeout);
    if (response.statusCode == 401) {
      await _authService.initHandle();
      response = await request(await _headers()).timeout(_timeout);
    }
    return response;
  }

  Future<Map<String, String>> _headers() async {
    final accessToken = await _authService.fetchAccessToken();
    return {
      AUTHORIZAION_KEY: '$AUTHORIZATION_PREFIX${accessToken.accessToken}',
      CONTENT_TYPE_KEY: CONTENT_TYPE,
    };
  }
}
