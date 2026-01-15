import 'package:flutter/material.dart';

import '../../utils/fonts/google_fonts_utils.dart';
import '../../utils/theme/color/color_theme.dart';

class TotalValueCard extends StatelessWidget {
  final String totalValue;

  const TotalValueCard({super.key, required this.totalValue});

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 10,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            colors: [
              ColorTheme.color.warehouseBackgroundColor.withAlpha(700),
              ColorTheme.color.warehouseBackgroundColor.withAlpha(500),
              ColorTheme.color.warehouseBackgroundColor.withAlpha(200),
              ColorTheme.color.warehouseBackgroundColor,
              const Color(0xFF2575FC),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            googleTextSands(
              'Total Value (with GST)',
              color: Colors.white70,
              fontSize: 22,
              fontWeight: FontWeight.w600,
            ),
            const SizedBox(height: 12),
            googleInterText(
              totalValue,
              color: Colors.white,
              fontSize: 34,
              fontWeight: FontWeight.w900,
            ),
          ],
        ),
      ),
    );
  }
}
