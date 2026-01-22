import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../fonts/google_fonts_utils.dart';
import 'text_code.dart';

Widget buildDetailRow(String label, String value, IconData icon) {
  return Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 20, color: Colors.grey.shade600),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 4),
            googleInterText(value, fontSize: 15, fontWeight: FontWeight.w500),
          ],
        ),
      ),
    ],
  );
}

Widget buildDropdownField({
  required String name,
  required String hintText,
  required String? value,
  required List<String> items,
  required ValueChanged<String?> onChanged,
}) {
  // Normalize DB value to match items (case-insensitive)
  final String? safeValue = value == null
      ? null
      : items.firstWhere(
          (e) => e.toLowerCase() == value.toLowerCase(),
          orElse: () => '',
        );

  return Column(
    children: [
      textFieldHighLight(name),
      DropdownButtonFormField<String>(
        isExpanded: true,
        value: (safeValue != null && safeValue.isNotEmpty) ? safeValue : null,
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: GoogleFonts.getFont(
            'Inter',
            color: Colors.grey,
            fontWeight: FontWeight.w400,
            fontSize: 16,
          ),
          floatingLabelBehavior: FloatingLabelBehavior.never,
          border: OutlineInputBorder(
            borderSide: const BorderSide(color: Colors.grey),
            borderRadius: BorderRadius.circular(10.0),
          ),
          enabledBorder: OutlineInputBorder(
            borderSide: const BorderSide(color: Colors.grey),
            borderRadius: BorderRadius.circular(10.0),
          ),
          focusedBorder: OutlineInputBorder(
            borderSide: const BorderSide(color: Colors.grey),
            borderRadius: BorderRadius.circular(10.0),
          ),
          alignLabelWithHint: true,
        ),
        items: items
            .map(
              (item) => DropdownMenuItem<String>(
                value: item,
                child: Text(item, style: const TextStyle(fontSize: 14)),
              ),
            )
            .toList(),
        onChanged: onChanged,
      ),
    ],
  );
}
