import 'package:business_inventory_app/api/model/login_model_api.dart';
import 'package:flutter/material.dart';

class ProductScreen extends StatelessWidget {
  final LoginModelApi? user;
  const ProductScreen({super.key, required this.user});

  static String routeName(String? companyName) =>
      '/${companyName ?? 'default'}/product';
  static String routePath(String? companyName) =>
      '/${companyName ?? 'default'}/product';

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: Center(child: Text('product')));
  }
}
