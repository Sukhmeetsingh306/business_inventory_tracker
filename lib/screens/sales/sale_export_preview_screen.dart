import 'package:flutter/material.dart';

import 'sales_report_printer.dart';

class SalesExportPreviewScreen extends StatelessWidget {
  final List<dynamic> salesData;
  final dynamic user;

  const SalesExportPreviewScreen({
    Key? key,
    required this.salesData,
    required this.user,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Sales Export Preview"),
        actions: [
          IconButton(
            icon: Icon(Icons.print),
            onPressed: () {
              _printReport(context);
            },
          ),
        ],
      ),
      body: salesData.isEmpty
          ? Center(child: Text("No data available"))
          : SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: const [
                  DataColumn(label: Text("Invoice")),
                  DataColumn(label: Text("Date")),
                  DataColumn(label: Text("Customer")),
                  DataColumn(label: Text("Amount")),
                  DataColumn(label: Text("Status")),
                ],
                rows: salesData.map((sale) {
                  return DataRow(
                    cells: [
                      DataCell(Text(sale["invoiceNo"].toString())),
                      DataCell(
                        Text(sale["invoiceDate"].toString().split("T")[0]),
                      ),
                      DataCell(Text(sale["customerName"] ?? "N/A")),
                      DataCell(Text("₹${sale["grandTotal"]}")),
                      DataCell(Text(sale["paymentStatus"])),
                    ],
                  );
                }).toList(),
              ),
            ),
    );
  }

  void _printReport(BuildContext context) {
    // ✅ Send entire data to PDF generator (will implement next)
    SalesReportPrinter.generateAndPrintReport(salesData, user);
  }
}
