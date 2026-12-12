import 'dart:async';
import 'dart:developer';
import 'package:noticeboard/routes/routing_constants.dart';
import 'package:noticeboard/services/deep_link/deep_link_service.dart';
import '../../global/global_constants.dart';
import '../../models/user_tokens.dart';
import '../notifications/push_token_service.dart';
import 'auth_service.dart';
import 'package:flutter/material.dart';
import '../../models/user_profile.dart';

class AuthRepository {
  AuthService _authService = AuthService();

  Future signInWithUsernamePassword(
      {String? username,
      String? password,
      required BuildContext context}) async {
    try {
      var userObj = {"username": username, "password": password};
      RefreshToken _refreshTokenObj =
          await _authService.fetchUserTokens(userObj);
      await _authService.storeRefreshToken(_refreshTokenObj);
      await _authService.initHandle();
      UserProfile userProfile = (await fetchUserProfile(context))!;
      await _authService.storeProfile(userProfile);
      unawaited(PushTokenService.instance.register());
      previousRoute = loginRoute;
      final String? pendingNotice = DeepLinkService.takePendingNotice();
      if (pendingNotice != null) {
        await DeepLinkService.openNotice(pendingNotice, goHomeOnError: true);
      } else {
        navigatorKey.currentState!.pushNamed(bottomNavigationRoute);
      }
    } catch (e) {
      throw Exception(e);
    }
  }

  Future checkIfAlreadySignedIn(String? initialNotice) async {
    RefreshToken refreshToken = await _authService.fetchRefreshToken();
    await Future.delayed(Duration(seconds: 1));
    previousRoute = launchingRoute;
    log(previousRoute);
    if (refreshToken.refreshToken != null) {
      await _authService.initHandle();
      unawaited(PushTokenService.instance.register());
      if (initialNotice != null) {
        await DeepLinkService.openNotice(initialNotice, goHomeOnError: true);
      } else {
        navigatorKey.currentState!.pushNamed(bottomNavigationRoute);
      }
    } else {
      DeepLinkService.openAfterLogin(initialNotice);
      navigatorKey.currentState!.pushNamed(loginRoute);
    }
  }

  Future<UserProfile?> fetchUserProfile(BuildContext context) async {
    try {
      UserProfile userProfileObj = await _authService.fetchUserProfile();

      return userProfileObj;
    } catch (e) {
      print(e.toString());
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text("Problem fetching profile"),
      ));
      return null;
    }
  }

  Future logout() async {
    await PushTokenService.instance.deregister();
    await _authService.clearSession();
    unawaited(PushTokenService.instance.dropToken());
  }

  Future<UserProfile> fetchProfileFromStorage() async {
    UserProfile userProfile = await _authService.fetchProfileFromStorage();
    return userProfile;
  }
}
