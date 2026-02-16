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

/// ✅ GLOBAL SALES NOTIFIER (Web + Mobile Safe)
class SalesNotifier {
  /// private instance
  static ValueNotifier<int>? _notifier;

  /// getter ensures always initialized
  static ValueNotifier<int> get notifier {
    _notifier ??= ValueNotifier<int>(0);
    return _notifier!;
  }

  /// notify change safely
  static void notifyChange() {
    if (_notifier == null) {
      _notifier = ValueNotifier<int>(0);
    }

    _notifier!.value = _notifier!.value + 1;
  }

  /// optional reset
  static void reset() {
    _notifier?.value = 0;
  }

  /// optional dispose (rarely needed)
  static void dispose() {
    _notifier?.dispose();
    _notifier = null;
  }
}
