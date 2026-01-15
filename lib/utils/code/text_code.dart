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
