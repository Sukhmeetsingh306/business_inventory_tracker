import 'package:flutter/material.dart';

import '../fonts/google_fonts_utils.dart';

Row textFieldHighLight(String highLightText) {
  return Row(
    children: [
      googleInterText(highLightText, fontSize: 15, fontWeight: FontWeight.w500),
    ],
  );
}
