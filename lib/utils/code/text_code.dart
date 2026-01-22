import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../fonts/google_fonts_utils.dart';

Row textFieldHighLight(String highLightText) {
  return Row(
    children: [
      googleInterText(highLightText, fontSize: 15, fontWeight: FontWeight.w500),
    ],
  );
}

class UpperCaseTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    return newValue.copyWith(text: newValue.text.toUpperCase());
  }
}

void showAppSnackBar(
  BuildContext context,
  String message, {
  Color? backgroundColor,
  Duration duration = const Duration(seconds: 3),
}) {
  if (!context.mounted) return;

  final messenger = ScaffoldMessenger.of(context);

  // Remove any existing SnackBars
  messenger.clearSnackBars();

  messenger.showSnackBar(
    SnackBar(
      content: Text(message),
      backgroundColor: backgroundColor ?? Colors.redAccent, // can be null
      duration: duration,
    ),
  );
}
