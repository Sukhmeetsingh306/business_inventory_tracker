import 'package:flutter/material.dart';

@immutable
class ColorThemeData {
  final whiteColor = const Color(0xffFFFFFF);
  final lustRedColor = const Color(0xffE11717);
  final transparentBack = Colors.transparent;
  final backgroundBlack = const Color.fromRGBO(15, 15, 14, 0.5);
  final deepPuceColor = const Color(0xffAC5F5F);
  final blackColor = const Color(0xff000000);
  final deleteColor = const Color(0xFFEF4444);
  final deleteColorDark = const Color(0xFFDC2626);

  // MARK: Background color
  final primaryBackground = const Color(0xff182026);
  final secondaryBackgroundColor = const Color(0xff101518);
  final warehouseBackgroundColor = const Color.fromRGBO(2, 70, 166, 1);

  // MARK: Text Color
  final textWhiteColor = const Color(0xffFFFFFF);
  final buttonBackgroundColor = const Color(0xFF6898AB);
  final tertiaryColor = const Color(0xFF928163);
  final errorColor = const Color(0xFFC4454D);
  final alternativeColor = const Color(0xFF1c262e);
  final mediumBlue = const Color.fromRGBO(36, 124, 255, 1);
  final dodgerBlue = const Color(0xFF2196F3);
  final grayColor = const Color(0xff9A9A9A);
  final returnColor = const Color(0xFFFB8C00);
  final creditColor = const Color(0xFF8E24AA);
  final paymentColor = const Color(0xFF00897B);

  final chipSelectedColor = const Color.fromARGB(228, 38, 105, 214);
  final chipUnselectedColor = const Color.fromARGB(255, 238, 238, 238);
  final greenColor = Colors.green;

  final scaffoldBackground = const Color(0xFFF5F7FA); // Light grey for the body

  // Text Colors
  final textGreyColor = const Color(0xFF8F9298);
  final textDarkColor = const Color(0xFF1A1A1A);

  // Functional Colors
  final accentColor = const Color(0xFFFFB300); // Amber
  final successColor = const Color(0xFF2ECC71);

  // TabBar Specifics
  final unselectedTab = const Color.fromARGB(255, 143, 146, 152);

  final List<Color> cancelButtonColor = [
    const Color(0xFFEF4444),
    const Color(0xFFDC2626),
  ];

  ColorThemeData();
}

// import 'package:flutter/material.dart';

// final colorScheme = ColorScheme.fromSeed(
//   brightness: Brightness.dark,
//   seedColor: const Color.fromARGB(255, 102, 6, 247),
//   background: const Color.fromARGB(255, 255, 255, 255),
//   error: const Color.fromRGBO(225, 23, 23, 1),
// )
