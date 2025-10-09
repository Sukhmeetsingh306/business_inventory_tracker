import 'package:flutter/material.dart';

class LoginAuthScreen extends StatefulWidget {
  const LoginAuthScreen({super.key});

  static String routeName = '/login-user';
  static String routePath = '/login-user';

  @override
  State<LoginAuthScreen> createState() => _LoginAuthScreenState();
}

class _LoginAuthScreenState extends State<LoginAuthScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(body: Center(child: Text('Login')));
  }
}
