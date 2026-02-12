import 'package:flutter/material.dart';

class SalesDataSource extends DataTableSource {
  final List<Map<String, dynamic>> sales;

  SalesDataSource(this.sales);

  @override
  DataRow? getRow(int index) {
    if (index >= sales.length) return null;

    final sale = sales[index];
    final pending = (sale["pendingAmount"] ?? 0).toDouble();

    return DataRow.byIndex(
      index: index,
      cells: [
        DataCell(Text(sale["invoiceNo"].toString())),
        DataCell(Text(sale["invoiceDate"].toString().split("T")[0])),
        DataCell(
          Text((sale["customerName"] ?? sale["billedTo"] ?? "N/A").toString()),
        ),
        DataCell(Text("₹ ${sale["grandTotal"]}")),
        DataCell(Text(sale["paymentStatus"])),
        DataCell(
          Text(
            pending == 0 ? "₹ 0" : "₹ ${pending.toStringAsFixed(2)}",
            style: TextStyle(
              color: pending < 0 ? Colors.red : Colors.green,
              fontWeight: FontWeight.w600,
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
