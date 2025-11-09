import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class SalesReportPrinter {
  static Future<void> generateAndPrintReport(
    List<dynamic> salesData,
    dynamic user,
  ) async {
    final pdf = pw.Document();

    double totalReceived = 0;
    double totalPending = 0;

    // Calculate aggregated totals
    for (var s in salesData) {
      final total = (s["grandTotal"] ?? 0).toDouble();
      final paid = (s["paidAmount"] ?? 0).toDouble();
      final pending = total - paid;

      totalReceived += paid;
      totalPending += pending;
    }

    final totalAmount = totalReceived + totalPending;

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Title
              pw.Text(
                "${user.companyName} - Sales Report",
                style: pw.TextStyle(
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 16),

              // Table
              pw.TableHelper.fromTextArray(
                headers: [
                  "Invoice",
                  "Date",
                  "Customer",
                  "Amount",
                  "Status",
                  "Pending",
                ],
                data: salesData.map((s) {
                  final total = (s["grandTotal"] ?? 0).toDouble();
                  final paid = (s["paidAmount"] ?? 0).toDouble();
                  final pending = total - paid;

                  return [
                    s["invoiceNo"] ?? "",
                    s["invoiceDate"].toString().split("T")[0],
                    (s["customerName"]?.toString().isNotEmpty ?? false)
                        ? s["customerName"]
                        : s["billedTo"] ?? "N/A",
                    "Rs ${total.toStringAsFixed(2)}",
                    s["paymentStatus"] ?? "",
                    pending <= 0 ? "Rs 0" : "Rs ${pending.toStringAsFixed(2)}",
                  ];
                }).toList(),
                headerStyle: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 11,
                ),
                cellStyle: const pw.TextStyle(fontSize: 10),
                border: pw.TableBorder.all(width: 0.5),
              ),

              pw.SizedBox(height: 20),

              // Summary Footer
              pw.Divider(),
              _summaryRow("Total Sales:", salesData.length.toString()),
              _summaryRow(
                "Total Received:",
                "Rs ${totalReceived.toStringAsFixed(2)}",
              ),
              _summaryRow(
                "Total Pending:",
                "Rs ${totalPending.toStringAsFixed(2)}",
              ),
              pw.Divider(),
              _summaryRow(
                "Total Amount:",
                "Rs ${totalAmount.toStringAsFixed(2)}",
                isBold: true,
              ),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(onLayout: (format) => pdf.save());
  }

  static pw.Widget _summaryRow(
    String title,
    String value, {
    bool isBold = false,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            title,
            style: pw.TextStyle(
              fontSize: 12,
              fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 12,
              fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}
