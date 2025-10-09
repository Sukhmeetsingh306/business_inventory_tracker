import 'package:flutter/material.dart';

import '../fonts/google_fonts_utils.dart';
import '../theme/color/color_theme.dart';

class AppTextButton extends StatelessWidget {
  final double? borderRadius;
  final List<Color>? gradientColors; // Accepts gradient colors
  final double? horizontalPadding;
  final double? verticalPadding;
  final double? buttonWidth;
  final double? buttonHeight;
  final String buttonText;
  final VoidCallback? onPressed;
  final double? fontSize;
  final Color? color;

  const AppTextButton({
    super.key,
    this.borderRadius,
    this.gradientColors,
    this.horizontalPadding,
    this.verticalPadding,
    this.buttonWidth,
    this.buttonHeight,
    this.fontSize,
    this.color,
    required this.buttonText,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: buttonWidth ?? double.maxFinite,
      height: buttonHeight ?? 52,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius ?? 16),
        gradient: gradientColors != null
            ? LinearGradient(
                colors: gradientColors!,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        color: gradientColors == null
            ? ColorTheme.color.warehouseBackgroundColor
            : null,
      ),
      child: TextButton(
        onPressed: onPressed,
        style: ButtonStyle(
          shape: WidgetStateProperty.all<RoundedRectangleBorder>(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(borderRadius ?? 16),
            ),
          ),
          padding: WidgetStateProperty.all<EdgeInsets>(
            EdgeInsets.symmetric(
              horizontal: horizontalPadding ?? 12,
              vertical: verticalPadding ?? 14,
            ),
          ),
        ),
        child: googleInterText(
          buttonText,
          fontSize: fontSize ?? 16,
          fontWeight: FontWeight.w600,
          color: color ?? Colors.white,
        ),
      ),
    );
  }
}
