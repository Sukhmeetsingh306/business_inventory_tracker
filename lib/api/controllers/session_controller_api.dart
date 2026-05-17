import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:go_router/go_router.dart';

import '../../screens/session/user_session.dart';

class SessionControllerApi {
  Future<void> handleSessionExpired(BuildContext context) async {
    final pref = await SharedPreferences.getInstance();
    await pref.clear();

    UserSession.instance.value = null;

    Future.microtask(() {
      if (context.mounted) {
        context.go('/login-user');
      }
    });
  }
}
