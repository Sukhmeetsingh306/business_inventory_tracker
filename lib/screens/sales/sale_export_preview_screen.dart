import 'dart:ui';

import 'package:flutter/material.dart';
import '../../utils/fonts/google_fonts_utils.dart';
import '../../utils/routes/navigation_routes.dart';
import '../../utils/theme/color/color_theme.dart';
import 'sales_report_printer.dart';

class SalesExportPreviewScreen extends StatelessWidget {
  final List<dynamic> salesData;
  final dynamic user;

  static String routeName(String companyName) =>
      '/$companyName/sales/sales-report-preview';
  static String routePath(String companyName) =>
      '/$companyName/sales/sales-report-preview';

  const SalesExportPreviewScreen({
    super.key,
    required this.salesData,
    required this.user,
  });

  @override
  Widget build(BuildContext context) {
    double totalReceived = 0;
    double totalPending = 0;

    final sortedSalesData = List<Map<String, dynamic>>.from(salesData)
      ..sort((a, b) {
        final dateA = DateTime.parse(a["invoiceDate"]);
        final dateB = DateTime.parse(b["invoiceDate"]);
        return dateA.compareTo(dateB); // ASCENDING
      });

    for (var sale in sortedSalesData) {
      final paid = (sale["paidAmount"] ?? 0).toDouble();
      final pending = (sale["pendingAmount"] ?? 0).toDouble();

      totalReceived += paid;
      totalPending += pending.abs();
    }

    //  IconButton(
    //             icon: const Icon(Icons.print),
    //             onPressed: () => _printReport(context),
    //           ),
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: ColorTheme.color.warehouseBackgroundColor,
        title: googleInterText(
          "Sales History Preview",
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: 20,
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
      ),
      body: salesData.isEmpty
          ? const Center(child: Text("No data available"))
          : Column(
              children: [
                Expanded(
                  child: PrimaryScrollController(
                    controller: ScrollController(),
                    child: ScrollConfiguration(
                      behavior: const MaterialScrollBehavior().copyWith(
                        dragDevices: {
                          PointerDeviceKind.mouse,
                          PointerDeviceKind.touch,
                          PointerDeviceKind.trackpad,
                        },
                      ),
                      child: Scrollbar(
                        thumbVisibility: true,
                        interactive: true,
                        child: SingleChildScrollView(
                          primary: true, // 🔥 IMPORTANT
                          scrollDirection: Axis.vertical,
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: DataTable(
                              headingRowHeight: 48,
                              dataRowMinHeight: 44,
                              dataRowMaxHeight: 56,
                              columns: const [
                                DataColumn(label: Text("Invoice")),
                                DataColumn(label: Text("Date")),
                                DataColumn(label: Text("Customer")),
                                DataColumn(label: Text("Amount")),
                                DataColumn(label: Text("Status")),
                                DataColumn(label: Text("Pending")),
                              ],
                              rows: sortedSalesData.map((sale) {
                                final pending = (sale["pendingAmount"] ?? 0)
                                    .toDouble();

                                return DataRow(
                                  cells: [
                                    DataCell(
                                      Text(sale["invoiceNo"].toString()),
                                    ),
                                    DataCell(
                                      Text(
                                        sale["invoiceDate"].toString().split(
                                          "T",
                                        )[0],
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
                      ),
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

                Container(
                  padding: EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 4,
                        offset: Offset(0, -2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            try {
                              _printReport(context, sortedSalesData);
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Error printing invoice: $e'),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                              }
                            }
                          },
                          icon: Icon(Icons.print),
                          label: Text('Print Invoice'),
                          style: OutlinedButton.styleFrom(
                            padding: EdgeInsets.symmetric(vertical: 14),
                            side: BorderSide(
                              color: ColorTheme.color.warehouseBackgroundColor,
                            ),
                            foregroundColor:
                                ColorTheme.color.warehouseBackgroundColor,
                          ),
                        ),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            // // Navigate back to sales dashboard or list
                            // context.go(
                            //   '/${user.companyName}/sales/list',
                            //   extra: user,
                            // );
                            pop(context);
                          },
                          icon: Icon(Icons.check),
                          label: Text('Done'),
                          style: ElevatedButton.styleFrom(
                            padding: EdgeInsets.symmetric(vertical: 14),
                            backgroundColor:
                                ColorTheme.color.warehouseBackgroundColor,
                            foregroundColor: Colors.white,
                          ),
                        ),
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

  void _printReport(
    BuildContext context,
    List<Map<String, dynamic>> sortedSalesData,
  ) {
    SalesReportPrinter.generateAndPrintReport(sortedSalesData, user);
  }
}
