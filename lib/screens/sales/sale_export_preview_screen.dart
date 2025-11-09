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
    double totalReceived = 0;
    double totalPending = 0;

    for (var sale in salesData) {
      final paid = (sale["paidAmount"] ?? 0).toDouble();
      final pending = (sale["pendingAmount"] ?? 0).toDouble();

      totalReceived += paid;
      totalPending += pending
          .abs(); // pending always stored as negative for partial/unpaid
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("Sales Export Preview"),
        actions: [
          IconButton(
            icon: const Icon(Icons.print),
            onPressed: () => _printReport(context),
          ),
        ],
      ),
      body: salesData.isEmpty
          ? const Center(child: Text("No data available"))
          : Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      columns: const [
                        DataColumn(label: Text("Invoice")),
                        DataColumn(label: Text("Date")),
                        DataColumn(label: Text("Customer")),
                        DataColumn(label: Text("Amount")),
                        DataColumn(label: Text("Status")),
                        DataColumn(label: Text("Pending")),
                      ],
                      rows: salesData.map((sale) {
                        final pending = (sale["pendingAmount"] ?? 0).toDouble();
                        return DataRow(
                          cells: [
                            DataCell(Text(sale["invoiceNo"].toString())),
                            DataCell(
                              Text(
                                sale["invoiceDate"].toString().split("T")[0],
                              ),
                            ),
                            DataCell(
                              Text(
                                (sale["customerName"] ??
                                        sale["billedTo"] ??
                                        "N/A")
                                    .toString(),
                              ),
                            ),
                            DataCell(Text("₹ ${sale["grandTotal"]}")),
                            DataCell(Text(sale["paymentStatus"])),
                            DataCell(
                              Text(
                                pending == 0
                                    ? "₹ 0"
                                    : "₹ ${pending.toStringAsFixed(2)}",
                                style: TextStyle(
                                  color: pending < 0
                                      ? Colors.red
                                      : Colors.green,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
                ),

                const Divider(thickness: 2),

                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _summaryRow("Total Sales:", salesData.length.toString()),
                      _summaryRow(
                        "Total Received:",
                        "₹ ${totalReceived.toStringAsFixed(2)}",
                      ),
                      _summaryRow(
                        "Total Pending:",
                        "₹ ${totalPending.toStringAsFixed(2)}",
                        color: Colors.red,
                      ),
                      const Divider(thickness: 1),
                      _summaryRow(
                        "Total Sales Amount:",
                        "₹ ${(totalReceived + totalPending).toStringAsFixed(2)}",
                        color: Colors.blue.shade700,
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _summaryRow(String title, String value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: color ?? Colors.black,
            ),
          ),
        ],
      ),
    );
  }

  void _printReport(BuildContext context) {
    SalesReportPrinter.generateAndPrintReport(salesData, user);
  }
}
