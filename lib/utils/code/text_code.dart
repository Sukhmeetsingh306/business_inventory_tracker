import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../fonts/google_fonts_utils.dart';

Row textFieldHighLight(String highLightText) {
  return Row(
    children: [
      Expanded(
        child: googleInterText(
          highLightText,
          fontSize: 15,
          fontWeight: FontWeight.w500,
          overflow: TextOverflow.ellipsis,
        ),
      ),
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

Widget buildInfoChip({
  required IconData icon,
  required String label,
  required String value,
  required Color color,
}) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
    decoration: BoxDecoration(
      color: color.withAlpha(45),
      borderRadius: BorderRadius.circular(6),
      border: Border.all(color: color.withAlpha(250)),
    ),
    child: Row(
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min, // 🔧 important
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              googleInterText(
                label,
                fontSize: 9,
                color: color.withAlpha(250),
                fontWeight: FontWeight.w500,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              googleInterText(
                value,
                fontSize: 11,
                color: color,
                fontWeight: FontWeight.w600,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

Widget summaryCard({
  required String title,
  required String value,
  required IconData icon,
  required Color color,
  Color? textColor,
}) {
  return Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      boxShadow: const [
        BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 4)),
      ],
    ),
    child: Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: googleInterText(
            title,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        googleInterText(
          value,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          color: textColor,
        ),
      ],
    ),
  );
}
