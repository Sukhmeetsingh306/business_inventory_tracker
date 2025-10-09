import 'package:business_inventory_app/utils/fonts/google_fonts_utils.dart';
import 'package:business_inventory_app/utils/space_widget_utils.dart';
import 'package:flutter/material.dart';

import '../../utils/theme/color/color_theme.dart';

class LoginAuthScreen extends StatefulWidget {
  const LoginAuthScreen({super.key});

  static String routeName = '/login-user';
  static String routePath = '/login-user';

  @override
  State<LoginAuthScreen> createState() => _LoginAuthScreenState();
}

class _LoginAuthScreenState extends State<LoginAuthScreen> {
  Widget pageCode(bool isLargeScreen, bool isLargeScreenWeb) {
    return Column(
      children: [
        sizedBoxH15(),
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: Colors.transparent.withAlpha(50),
            borderRadius: BorderRadius.circular(16), // rounded corners
            boxShadow: [
              BoxShadow(
                color: Colors.white.withAlpha(20),
                blurRadius: 6,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Image.asset(
              'assets/images/warehouse.png',
              color: Colors.white,
            ),
          ),
        ),
        sizedBoxH15(),
        googleInterTextWeight4Font16(
          'Inventory Management',
          color: ColorTheme.color.textWhiteColor,
          fontSize: 28,
          fontWeight: FontWeight.w600,
        ),
        sizedBoxH5(),
        googleInterTextWeight4Font16(
          'Manage your inventory efficiently',
          color: ColorTheme.color.textWhiteColor,
          fontSize: 16,
          fontWeight: FontWeight.w400,
        ),
        sizedBoxH10(),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/images/background_image.jpg', fit: BoxFit.cover),
          Container(
            color: ColorTheme.color.warehouseBackgroundColor.withAlpha(700),
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              bool isLargeScreen = constraints.maxWidth > 900;
              bool isLargeScreenWeb = constraints.maxWidth > 450;
              return isLargeScreen
                  ? Center(child: pageCode(isLargeScreen, isLargeScreenWeb))
                  : SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 30,
                          vertical: 15,
                        ),
                        child: pageCode(isLargeScreen, isLargeScreenWeb),
                      ),
                    );
            },
          ),
        ],
      ),
    );
  }
}
