import 'package:flutter/material.dart';

import '../../api/model/login_model_api.dart';
import '../../utils/fonts/google_fonts_utils.dart';
import '../../utils/theme/color/color_theme.dart';

class AddNewProduct extends StatelessWidget {
  final LoginModelApi user;

  const AddNewProduct({super.key, required this.user});

  static String routeName(String companyName) =>
      '/$companyName/product/add-product';
  static String routePath(String companyName) =>
      '/$companyName/product/add-product';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: AppBar(
        backgroundColor: ColorTheme.color.warehouseBackgroundColor,
        title: googleInterText(
          "Add Product",
          color: ColorTheme.color.textWhiteColor,
          fontWeight: FontWeight.w700,
          fontSize: 24,
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 6,
        centerTitle: true,
        actions: [],
      ),
      body: Center(child: googleInterText('adding Products')),
    );
  }
}
