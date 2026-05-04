import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../api/model/login_model_api.dart';
import 'payment/view/customer_sales_full_screen.dart';

class CustomerSalesLoaderScreen extends StatefulWidget {
  final String customerId;

  const CustomerSalesLoaderScreen({super.key, required this.customerId});

  @override
  State<CustomerSalesLoaderScreen> createState() =>
      _CustomerSalesLoaderScreenState();
}

class _CustomerSalesLoaderScreenState extends State<CustomerSalesLoaderScreen> {
  LoginModelApi? _user;

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    final pref = await SharedPreferences.getInstance();
    final userJson = pref.getString("user");

    if (userJson != null) {
      final decoded = jsonDecode(userJson);
      setState(() {
        _user = LoginModelApi.fromJson(decoded);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return CustomerSalesFullScreen(customerId: widget.customerId, user: _user!);
  }
}
