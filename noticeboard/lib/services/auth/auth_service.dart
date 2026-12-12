import 'dart:convert';
import 'package:noticeboard/models/user_profile.dart';
import '../../global/theme_controller.dart';
import '../endpoints/urls.dart';
import '../notifications/push_token_service.dart';
import 'package:http/http.dart' as http;
import '../../models/user_tokens.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthService {
  final storage = new FlutterSecureStorage();

  Future<void> initHandle() async {
    AccessToken accessTokenObj = await fetchAccessTokenFromRefresh();
    await storeAccessToken(accessTokenObj);
  }

  Future<RefreshToken> fetchUserTokens(dynamic obj) async {
    try {
      final http.Response postResponse = await http.post(
          Uri.parse(BASE_URL + EP_REFRESH_TOKEN),
          headers: {CONTENT_TYPE_KEY: CONTENT_TYPE},
          body: jsonEncode(obj));
      if (postResponse.statusCode == 200) {
        return RefreshToken.fromJSON(jsonDecode(postResponse.body));
      } else {
        throw Exception('Login Failed');
      }
    } catch (e) {
      throw Exception('Login Failed');
    }
  }

  Future storeRefreshToken(RefreshToken userRefreshToken) async {
    await storage.write(
        key: "refreshToken", value: userRefreshToken.refreshToken);
  }

  Future storeAccessToken(AccessToken userAccessToken) async {
    await storage.write(key: "accessToken", value: userAccessToken.accessToken);
  }

  Future storeProfile(UserProfile userProfile) async {
    if (userProfile.picUrl != null) {
      await storage.write(key: "picUrl", value: BASE_URL + userProfile.picUrl!);
    } else {
      await storage.write(key: "picUrl", value: "");
    }
    await storage.write(key: "fullName", value: userProfile.fullName);
    await storage.write(key: "degreeName", value: userProfile.degreeName);
    await storage.write(key: "currentYear", value: userProfile.currentYear);
    await storage.write(key: "branchName", value: userProfile.branchName);
  }

  Future<UserProfile> fetchProfileFromStorage() async {
    String? picUrl = await storage.read(key: "picUrl");
    String? fullName = await storage.read(key: "fullName");
    String? degreeName = await storage.read(key: "degreeName");
    String? currentYear = await storage.read(key: "currentYear");
    String? branchName = await storage.read(key: "branchName");
    UserProfile userProfile = UserProfile(
        picUrl: picUrl,
        fullName: fullName,
        degreeName: degreeName,
        currentYear: currentYear,
        branchName: branchName);
    return userProfile;
  }

  Future<RefreshToken> fetchRefreshToken() async {
    String? refreshToken = await storage.read(key: "refreshToken");

    return RefreshToken(refreshToken: refreshToken);
  }

  Future<AccessToken> fetchAccessToken() async {
    String? accessToken = await storage.read(key: "accessToken");

    return AccessToken(accessToken: accessToken);
  }

  /// Wipes everything about the person, but not what belongs to the install
  Future clearSession() async {
    final Map<String, String?> kept = {
      for (final key in [installIdKey, themeModeKey])
        key: await storage.read(key: key)
    };
    await storage.deleteAll();
    for (final entry in kept.entries) {
      if (entry.value != null) {
        await storage.write(key: entry.key, value: entry.value);
      }
    }
  }

  Future<AccessToken> fetchAccessTokenFromRefresh() async {
    try {
      RefreshToken refreshTokenObj = await fetchRefreshToken();

      var refreshObj = {"refresh": refreshTokenObj.refreshToken};
      final http.Response postResponse = await http.post(
          Uri.parse(BASE_URL + EP_ACCESS_TOKEN),
          headers: {CONTENT_TYPE_KEY: CONTENT_TYPE},
          body: jsonEncode(refreshObj));

      if (postResponse.statusCode == 200) {
        return AccessToken.fromJSON(jsonDecode(postResponse.body));
      } else {
        throw Exception('Unable to Access');
      }
    } catch (e) {
      throw Exception('Unable to Access');
    }
  }

  Future<UserProfile> fetchUserProfile() async {
    //AccessToken accessTokenObj = await fetchAccessTokenFromRefresh();
    try {
      AccessToken accessTokenObj = await fetchAccessToken();
      print(accessTokenObj.accessToken);
      final http.Response userProfileResponse = await http
          .get(Uri.parse(BASE_URL + EP_WHO_AM_I), headers: {
        AUTHORIZAION_KEY: AUTHORIZATION_PREFIX + accessTokenObj.accessToken!
      });

      if (userProfileResponse.statusCode == 200) {
        return UserProfile.fromJSON(jsonDecode(userProfileResponse.body));
      } else {
        throw Exception('Unable to fetch profile of user');
      }
    } catch (e) {
      throw Exception('Unable to fetch profile of user');
    }
  }
}
