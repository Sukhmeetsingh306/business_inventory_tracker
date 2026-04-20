import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

class SettlementPdfGenerator {
  static Future<void> generateAndPrint({
    required Map<String, dynamic> settlement,
    required Map<String, dynamic> user,
  }) async {
    final pdf = pw.Document();

    final customer = settlement["customer"];

    pdf.addPage(
      pw.Page(
        margin: const pw.EdgeInsets.all(24),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              /// 🔥 HEADER
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    user["companyName"] ?? "",
                    style: pw.TextStyle(
                      fontSize: 18,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(
                        "PAYMENT RECEIPT",
                        style: pw.TextStyle(
                          fontSize: 16,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Text(
                        settlement["type"] ?? "",
                        style: pw.TextStyle(
                          fontSize: 10,
                          color: PdfColors.green,
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              pw.SizedBox(height: 20),

              /// 🔥 BILL TO
              pw.Text(
                "Bill To",
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(height: 6),

              pw.Text(customer["name"] ?? ""),
              pw.Text("Ph: ${customer["phone"] ?? ""}"),

              if (customer["email"] != null &&
                  customer["email"].toString().trim().isNotEmpty)
                pw.Text("Email: ${customer["email"]}"),

              pw.SizedBox(height: 20),

              pw.Divider(),

              /// 🔥 DETAILS
              _infoRow("Date", settlement["date"]),
              _infoRow("Payment Method", settlement["paymentMethod"]),
              _infoRow("Transaction Type", settlement["type"]),

              pw.SizedBox(height: 20),

              /// 🔥 AMOUNT BOX
              pw.Container(
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey300),
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Column(
                  children: [
                    _amountRow("Amount Paid", settlement["amount"]),
                    pw.SizedBox(height: 6),
                    _amountRow("Remaining Balance", settlement["remaining"]),
                  ],
                ),
              ),

              pw.SizedBox(height: 30),

              /// 🔥 FOOTER NOTE
              pw.Text(
                "This is a system generated receipt.",
                style: pw.TextStyle(fontSize: 10),
              ),

              pw.Spacer(),

              /// 🔥 SIGNATURE
              pw.Align(
                alignment: pw.Alignment.centerRight,
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text("For ${user["companyName"]}"),
                    pw.SizedBox(height: 40),
                    pw.Text(
                      "Authorized Signatory",
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(onLayout: (format) async => pdf.save());
  }

  /// 🔹 Helpers

  static pw.Widget _infoRow(String label, dynamic value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 4),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label),
          pw.Text(
            value?.toString() ?? "",
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
          ),
        ],
      ),
    );
  }

  static pw.Widget _amountRow(String label, dynamic value) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(label),
        pw.Text(
          "₹${value.toString()}",
          style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
        ),
      ],
    );
  }
}
