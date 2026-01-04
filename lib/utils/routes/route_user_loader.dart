import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../api/model/login_model_api.dart';

typedef UserWidgetBuilder =
    Widget Function(BuildContext context, LoginModelApi user);

class UserRouteBuilder extends StatelessWidget {
  final Object? extra;
  final UserWidgetBuilder builder;

  const UserRouteBuilder({
    super.key,
    required this.extra,
    required this.builder,
  });

  Future<LoginModelApi?> _loadUser() async {
    // 1️⃣ If already LoginModelApi
    if (extra is LoginModelApi) {
      return extra as LoginModelApi;
    }

    // 2️⃣ If JSON string
    if (extra is String) {
      try {
        return LoginModelApi.fromLogin(jsonDecode(extra as String));
      } catch (_) {}
    }

    // 3️⃣ Fallback to SharedPreferences
    final pref = await SharedPreferences.getInstance();
    final userJson = pref.getString('user');
    if (userJson == null) return null;

    try {
      return LoginModelApi.fromLogin(jsonDecode(userJson));
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<LoginModelApi?>(
      future: _loadUser(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: Text('User not found. Please login again')),
          );
        }

        return builder(context, snapshot.data!);
      },
    );
  }
}
