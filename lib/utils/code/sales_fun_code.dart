import 'package:flutter/material.dart';

import '../../api/model/sales_model_api.dart';

class SalesCalc {
  static double _safe(num? v) => (v ?? 0).toDouble();

  /// Base amount (before GST)
  static double baseAmount(SaleModelApi sale) {
    return _safe(sale.subtotal);
  }

  /// Total GST
  static double gstAmount(SaleModelApi sale) {
    return _safe(sale.totalGST);
  }

  /// Final amount user pays
  static double finalAmount(SaleModelApi sale) {
    return _safe(sale.grandTotal);
  }

  /// CGST amount
  static double cgst(SaleModelApi sale) {
    return _safe(sale.totalCGST);
  }

  /// SGST amount
  static double sgst(SaleModelApi sale) {
    return _safe(sale.totalSGST);
  }

  /// Per-item helpers
  static double itemBase(SaleItemModelApi item) {
    return _safe(item.costAmount);
  }

  static double itemFinal(SaleItemModelApi item) {
    return _safe(item.amount);
  }

  static String money(num v) => '₹${v.toStringAsFixed(2)}';
}

class SalesNotifier {
  /// Never nullable, never recreated
  static final ValueNotifier<int> notifier = ValueNotifier<int>(0);

  /// Trigger refresh everywhere
  static void notify() {
    notifier.value++;
  }

  /// Optional reset
  static void reset() {
    notifier.value = 0;
  }
}
