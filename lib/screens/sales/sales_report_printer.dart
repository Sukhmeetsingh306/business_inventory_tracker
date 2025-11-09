import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class SalesReportPrinter {
  static Future<void> generateAndPrintReport(
    List<dynamic> salesData,
    dynamic user,
  ) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (_) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                "${user.companyName} - Sales Report",
                style: pw.TextStyle(
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 16),
              pw.Table.fromTextArray(
                headers: ["Invoice", "Date", "Customer", "Amount", "Status"],
                data: salesData.map((s) {
                  return [
                    s["invoiceNo"],
                    s["invoiceDate"].toString().split("T")[0],
                    s["customerName"] ?? "N/A",
                    "₹${s["grandTotal"]}",
                    s["paymentStatus"],
                  ];
                }).toList(),
              ),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (format) => pdf.save(),
      name: "Sales_Report.pdf",
    );
  }
}
