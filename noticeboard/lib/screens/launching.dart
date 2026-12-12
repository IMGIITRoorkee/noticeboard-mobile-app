import 'package:flutter/material.dart';
import 'package:noticeboard/routes/routing_constants.dart';
import 'package:noticeboard/styles/launching_constants.dart';
import 'package:noticeboard/styles/profile_constants.dart';

import '../global/global_constants.dart';
import '../services/auth/auth_repository.dart';
import '../services/deep_link/deep_link_service.dart';
import '../services/notifications/push_tap_service.dart';
import '../global/global_functions.dart';
import '../styles/login_constants.dart';

class Launcher extends StatefulWidget {
  @override
  _LauncherState createState() => _LauncherState();
}

class _LauncherState extends State<Launcher> {
  final _authRepository = AuthRepository();

  @override
  void initState() {
    initiateBrain();
    super.initState();
  }

  Future initiateBrain() async {
    String? initialNotice;
    try {
      initialNotice = await DeepLinkService.initialNoticeId() ??
          await PushTapService.instance.initialNoticeId();
      await _authRepository.checkIfAlreadySignedIn(initialNotice);
    } catch (e) {
      showGenericError();
      DeepLinkService.openAfterLogin(initialNotice);
      // Being offline also ends up here, so the session is left in place
      navigatorKey.currentState!.pushNamed(loginRoute);
    }
    DeepLinkService.listen();
    PushTapService.instance.listen();
  }

  @override
  Widget build(BuildContext context) {
    final double _width = MediaQuery.of(context).size.width;
    final double _height = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: globalWhiteColor,
      body: SafeArea(
        child: Container(
          color: Colors.white,
          width: _width,
          height: _height,
          child: Stack(
            children: [
              Positioned.fill(
                  child: Align(
                      alignment: Alignment.center,
                      child: mainLaunchingLogo(_width, _height))),
              Positioned(left: 0, right: 0, bottom: 80, child: spinner()),
              Positioned(
                  left: 0,
                  right: 0,
                  bottom: 10,
                  child: lotsOfLove(context, _width))
            ],
          ),
        ),
      ),
    );
  }
}
