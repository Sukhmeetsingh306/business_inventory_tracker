import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../fonts/google_fonts_utils.dart';
import '../space_widget_utils.dart';
import '../theme/color/color_theme.dart';

Widget pageCode(bool isLargeScreen, bool isLargeScreenWeb, Widget bottomCode) {
  return Column(
    children: [
      kIsWeb ? const SizedBox(height: 30) : sizedBoxH15(),
      Container(
        width: 80,
        height: 80,
        decoration: BoxDecoration(
          color: Colors.transparent.withAlpha(50),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.white.withAlpha(20),
              blurRadius: 6,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Padding(
          padding: EdgeInsets.all(12),
          child: Image.asset('assets/icon/warehouse.png', color: Colors.white),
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
      sizedBoxH15(),
      bottomCode,
    ],
  );
}

Widget dividerVertical() {
  return Container(
    width: 1,
    color: Colors.grey[300],
    margin: const EdgeInsets.symmetric(horizontal: 24),
  );
}
