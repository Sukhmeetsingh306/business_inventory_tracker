import 'package:flutter/material.dart';

import '../fonts/google_fonts_utils.dart';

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
