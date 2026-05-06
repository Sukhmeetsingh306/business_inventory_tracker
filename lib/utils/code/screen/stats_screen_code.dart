import 'package:flutter/material.dart';

import '../../fonts/google_fonts_utils.dart';

Widget buildStatMiniCard({
  required String title,
  required String value,
  required IconData icon,
  required Color color,
  required bool isLargeScreen,
}) {
  return Container(
    height: isLargeScreen ? 92 : null,
    padding: isLargeScreen
        ? const EdgeInsets.symmetric(horizontal: 16, vertical: 14)
        : const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: Colors.grey.shade200),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(isLargeScreen ? 0.04 : 0.03),
          blurRadius: isLargeScreen ? 12 : 10,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: Row(
      children: [
        if (isLargeScreen)
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withOpacity(0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: color),
          )
        else
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: color),
          ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            mainAxisAlignment: isLargeScreen
                ? MainAxisAlignment.center
                : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              googleInterText(
                title,
                fontSize: isLargeScreen ? 13 : 12,
                color: Colors.grey.shade600,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              googleInterText(
                value,
                fontSize: isLargeScreen ? 18 : 15,
                fontWeight: FontWeight.bold,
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

Widget buildHeaderSummary({
  required String title,
  required bool isLargeScreen,
  String? subtitle,
  IconData? icon,
}) {
  Widget iconBox(double size) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        icon ?? Icons.assignment_return_rounded,
        color: Colors.white,
        size: size,
      ),
    );
  }

  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [
          Color.fromRGBO(2, 70, 166, 1),
          Color.fromRGBO(33, 105, 210, 1),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(18),
      boxShadow: [
        BoxShadow(
          color: const Color.fromRGBO(2, 70, 166, 1).withOpacity(0.12),
          blurRadius: 14,
          offset: const Offset(0, 6),
        ),
      ],
    ),
    child: isLargeScreen
        ? Column(
            children: [
              const SizedBox(height: 25),
              iconBox(100),
              const SizedBox(height: 20),
              googleInterText(
                title,
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
              const SizedBox(height: 15),
              googleInterText(
                subtitle ?? '',
                fontSize: 18,
                fontWeight: FontWeight.w500,
                color: Colors.white.withOpacity(0.88),
              ),
            ],
          )
        : Row(
            children: [
              iconBox(24),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    googleInterText(
                      title,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                    const SizedBox(height: 4),
                    googleInterText(
                      subtitle ?? '',
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: Colors.white.withOpacity(0.88),
                    ),
                  ],
                ),
              ),
            ],
          ),
  );
}

Widget buildAmountTile({
  required String title,
  required double amount,
  required Color color,
  required IconData icon,
}) {
  return Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: color.withOpacity(0.08),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: color.withOpacity(0.18)),
    ),
    child: Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withOpacity(0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color),
        ),

        const SizedBox(width: 14),

        Expanded(
          child: googleInterText(
            title,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),

        googleInterText(
          "₹${amount.toStringAsFixed(2)}",
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ],
    ),
  );
}


  Widget buildQuickDateChip({
    required String label,
    required VoidCallback onTap,
  }) {
    return ActionChip(
      label: Text(label),
      onPressed: onTap,
      backgroundColor: Colors.blue.withOpacity(0.08),
      side: BorderSide(color: Colors.blue.withOpacity(0.15)),
      labelStyle: TextStyle(
        color: Colors.blue.shade700,
        fontWeight: FontWeight.w600,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    );
  }

   Widget buildDateFieldTile({
    required String label,
    required String value,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 20, color: Colors.blue.shade700),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  googleInterText(
                    label,
                    fontSize: 13,
                    color: Colors.grey.shade600,
                  ),
                  const SizedBox(height: 4),
                  googleInterText(
                    value,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              size: 16,
              color: Colors.grey.shade500,
            ),
          ],
        ),
      ),
    );
  }