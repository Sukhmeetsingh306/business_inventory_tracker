import 'package:flutter/material.dart';

class SalesDataSource extends DataTableSource {
  final List<Map<String, dynamic>> sales;

  SalesDataSource(this.sales);

  @override
  DataRow? getRow(int index) {
    if (index >= sales.length) return null;

    final sale = sales[index];

    final String invoiceNo = sale["invoiceNo"]?.toString() ?? "";

    final String date = sale["invoiceDate"] != null
        ? sale["invoiceDate"].toString().split("T")[0]
        : "";

    final String customer = (sale["customerName"] ?? sale["billedTo"] ?? "N/A")
        .toString();

    final double grandTotal = (sale["grandTotal"] ?? 0).toDouble();

    final String paymentStatus = sale["paymentStatus"] ?? "Paid";

    final String saleStatus = (sale["status"] ?? "Confirmed").toString();

    final bool isCancelled = saleStatus.toLowerCase() == "cancelled";

    double pendingAmount = 0;

    if (!isCancelled) {
      final paymentStatus = (sale["paymentStatus"] ?? "").toString();

      if (paymentStatus == "Partial" || paymentStatus == "Unpaid") {
        pendingAmount = (sale["dueAmount"] ?? 0).toDouble();
      }
    }

    // /// ✅ Correct Pending Calculation
    // if (saleStatus != "Cancelled") {
    //   if (paymentStatus == "Unpaid" || paymentStatus == "Partial") {
    //     pendingAmount = (sale["dueAmount"] ?? 0).toDouble();
    //   }
    // }

    return DataRow.byIndex(
      index: index,
      cells: [
        /// Invoice
        DataCell(Text(invoiceNo)),

        /// Date
        DataCell(Text(date)),

        /// Customer
        DataCell(Text(customer)),

        /// Total Amount
        DataCell(Text("₹ ${grandTotal.toStringAsFixed(2)}")),

        /// Payment Status
        DataCell(
          Text(
            paymentStatus,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: paymentStatus == "Paid"
                  ? Colors.green
                  : paymentStatus == "Partial"
                  ? Colors.orange
                  : Colors.red,
            ),
          ),
        ),

        /// Pending Amount
        DataCell(
          Text(
            pendingAmount > 0 ? "₹ ${pendingAmount.toStringAsFixed(2)}" : "-",
            style: TextStyle(
              color: pendingAmount > 0 ? Colors.red : Colors.grey,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),

        /// Sale Status (NEW COLUMN)
        DataCell(
          Text(
            saleStatus,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: saleStatus == "Cancelled" ? Colors.red : Colors.green,
            ),
          ),
        ),
      ],
    );
  }

  @override
  int get rowCount => sales.length;

  @override
  bool get isRowCountApproximate => false;

  @override
  int get selectedRowCount => 0;
}
