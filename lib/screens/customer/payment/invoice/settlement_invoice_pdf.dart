import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

class SettlementPdfGenerator {
  static pw.Font? _regularFont;
  static pw.Font? _boldFont;

  static Future<void> _loadFonts() async {
    _regularFont ??= await PdfGoogleFonts.interRegular();
    _boldFont ??= await PdfGoogleFonts.interBold();
  }

  static pw.TextStyle _text({
    double size = 10,
    bool bold = false,
    PdfColor? color,
  }) {
    return pw.TextStyle(
      font: bold ? _boldFont : _regularFont,
      fontSize: size,
      fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
      color: color,
    );
  }

  static Future<void> generateAndPrint({
    required Map<String, dynamic> settlement,
    required Map<String, dynamic> user,
  }) async {
    await _loadFonts();

    final pdf = pw.Document();

    final customer = settlement["customer"] ?? {};

    final isRefund = settlement["type"] == "Pay Customer";

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(20),

        /// 🔹 FOOTER
        footer: (context) {
          return pw.Column(
            children: [
              pw.Divider(),

              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'Invoice from Inventory Manager',
                    style: _text(size: 8, color: PdfColors.grey700),
                  ),

                  pw.Text(
                    'Page ${context.pageNumber} of ${context.pagesCount}',
                    style: _text(size: 8),
                  ),
                ],
              ),
            ],
          );
        },

        build: (context) => [
          /// 🔥 HEADER
          _buildHeader(settlement, user, isRefund),

          pw.SizedBox(height: 15),

          /// 🔥 DETAILS
          _buildDetailsTable(settlement, customer, user),

          pw.SizedBox(height: 15),

          /// 🔥 PAYMENT INFO
          _buildPaymentInfo(settlement, isRefund),

          pw.SizedBox(height: 15),

          /// 🔥 AMOUNTS
          _buildAmounts(settlement, isRefund),

          pw.SizedBox(height: 15),

          /// 🔥 TERMS + SIGNATURE
          _buildTermsAndSignature(user),

          pw.SizedBox(height: 18),

          /// 🔥 THANK YOU
          pw.Center(
            child: pw.Text(
              "Thanks for Your Business",
              style: _text(size: 10, bold: true),
            ),
          ),
        ],
      ),
    );

    await Printing.layoutPdf(onLayout: (format) => pdf.save());
  }

  /// 🔹 HEADER
  static pw.Widget _buildHeader(
    Map<String, dynamic> settlement,
    Map<String, dynamic> user,
    bool isRefund,
  ) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(user["companyName"] ?? "", style: _text(size: 18, bold: true)),

        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Text("PAYMENT RECEIPT", style: _text(size: 12, bold: true)),

            pw.Text(
              settlement["type"] ?? "",
              style: _text(
                size: 10,
                color: isRefund ? PdfColors.red : PdfColors.green,
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// 🔹 DETAILS TABLE
  static pw.Widget _buildDetailsTable(
    Map<String, dynamic> settlement,
    Map<String, dynamic> customer,
    Map<String, dynamic> user,
  ) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey400),
      children: [
        pw.TableRow(
          decoration: pw.BoxDecoration(color: PdfColors.grey300),
          children: [
            _cellHeader("Business Details"),
            _cellHeader("Customer Details"),
          ],
        ),

        pw.TableRow(
          children: [
            pw.Padding(
              padding: const pw.EdgeInsets.all(8),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(user["companyName"] ?? "", style: _text(bold: true)),
                ],
              ),
            ),

            pw.Padding(
              padding: const pw.EdgeInsets.all(8),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(customer["name"] ?? "", style: _text(bold: true)),

                  if (customer["phone"] != null)
                    pw.Text(
                      "Phone: ${customer["phone"]}",
                      style: _text(size: 9),
                    ),

                  if (customer["email"] != null &&
                      customer["email"].toString().trim().isNotEmpty)
                    pw.Text(
                      "Email: ${customer["email"]}",
                      style: _text(size: 9),
                    ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// 🔹 PAYMENT INFO
  static pw.Widget _buildPaymentInfo(
    Map<String, dynamic> settlement,
    bool isRefund,
  ) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey400),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text("Transaction Type: ${settlement["type"]}"),

          pw.SizedBox(height: 4),

          pw.Text("Payment Method: ${settlement["paymentMethod"]}"),

          pw.SizedBox(height: 4),

          pw.Text("Date: ${settlement["date"]}"),

          pw.SizedBox(height: 4),

          pw.Text("Status: ${isRefund ? "Refunded" : "Received"}"),
        ],
      ),
    );
  }

  /// 🔹 AMOUNTS
  static pw.Widget _buildAmounts(
    Map<String, dynamic> settlement,
    bool isRefund,
  ) {
    final amount = (settlement["amount"] ?? 0).toDouble();

    final remainingDue = (settlement["remainingDue"] ?? 0).toDouble();

    final remainingCredit = (settlement["remainingCredit"] ?? 0).toDouble();

    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey400),
      ),
      child: pw.Column(
        children: [
          _row(isRefund ? "Refund Amount" : "Payment Amount", amount),

          _row("Remaining Due", remainingDue),

          _row("Remaining Credit", remainingCredit),

          pw.Divider(thickness: 1.2),

          _row("Net Settlement", amount, bold: true),
        ],
      ),
    );
  }

  /// 🔹 TERMS + SIGNATURE
  static pw.Widget _buildTermsAndSignature(Map<String, dynamic> user) {
    final terms = [
      "Payments once recorded cannot be modified.",
      "Refunds are processed as per company policy.",
      "Subject to jurisdiction.",
    ];

    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey400),
      columnWidths: {
        0: const pw.FlexColumnWidth(1),
        1: const pw.FlexColumnWidth(1),
      },
      children: [
        pw.TableRow(
          decoration: pw.BoxDecoration(color: PdfColors.grey300),
          children: [
            _cellHeader("Terms & Conditions"),

            _cellHeader("Authorized Signature"),
          ],
        ),

        pw.TableRow(
          children: [
            pw.Padding(
              padding: const pw.EdgeInsets.all(8),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: terms
                    .map(
                      (e) => pw.Padding(
                        padding: const pw.EdgeInsets.only(bottom: 4),
                        child: pw.Text(e, style: _text(size: 8)),
                      ),
                    )
                    .toList(),
              ),
            ),

            pw.Padding(
              padding: const pw.EdgeInsets.all(8),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text("For ${user["companyName"]}", style: _text(size: 10)),

                  pw.SizedBox(height: 35),

                  pw.Text(
                    "Authorized Signatory",
                    style: _text(size: 10, bold: true),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  static pw.Widget _row(String label, double value, {bool bold = false}) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(label, style: _text(bold: bold)),

        pw.Text("₹${value.toStringAsFixed(2)}", style: _text(bold: bold)),
      ],
    );
  }

  static pw.Widget _cellHeader(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Text(text, style: _text(bold: true)),
    );
  }
}
