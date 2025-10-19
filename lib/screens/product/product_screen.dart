import 'package:business_inventory_app/api/model/login_model_api.dart';
import 'package:flutter/material.dart';

import '../../utils/fonts/google_fonts_utils.dart';
import '../../utils/theme/color/color_theme.dart';

class ProductScreen extends StatelessWidget {
  final LoginModelApi? user;
  const ProductScreen({super.key, required this.user});

  static String routeName(String? companyName) =>
      '/${companyName ?? 'default'}/product';
  static String routePath(String? companyName) =>
      '/${companyName ?? 'default'}/product';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: AppBar(
        backgroundColor: ColorTheme.color.warehouseBackgroundColor,
        title: googleInterText(
          "Products",
          color: ColorTheme.color.textWhiteColor,
          fontWeight: FontWeight.w700,
          fontSize: 24,
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 6,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.add, color: Colors.white),
            tooltip: 'Add Product',
            onPressed: () {
              // Implement logout functionality here
            },
          ),
        ],
      ),
    );
  }
}
