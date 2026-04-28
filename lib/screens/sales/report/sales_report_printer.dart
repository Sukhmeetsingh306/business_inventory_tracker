import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class SalesReportPrinter {
  static Future<void> generateAndPrintReport(
    List<dynamic> salesData,
    dynamic user,
  ) async {
    final pdf = pw.Document();

    double totalSalesAmount = 0;
    double totalReceived = 0;
    double totalPending = 0;
    int totalInvoices = 0;

    //---------------------------------------
    // CALCULATE TOTALS (TALLY STYLE)
    //---------------------------------------
    for (var sale in salesData) {
      final status = (sale["status"] ?? "Confirmed").toString();

      final isCancelled = status.toLowerCase() == "cancelled";

      final grandTotal = (sale["grandTotal"] ?? 0).toDouble();

      final paidAmount = (sale["paidAmount"] ?? 0).toDouble();

      final pendingAmount = isCancelled
          ? 0
          : (sale["paymentStatus"] == "Partial" ||
                sale["paymentStatus"] == "Unpaid")
          ? (sale["dueAmount"] ?? 0).toDouble()
          : 0;

      totalInvoices++;
      if (!isCancelled) {
        totalSalesAmount += grandTotal;
        totalReceived += paidAmount;
        totalPending += pendingAmount;
      }
    }

    //---------------------------------------
    // BUILD PDF
    //---------------------------------------

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(20),

        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,

            children: [
              //---------------------------------------
              // HEADER
              //---------------------------------------
              pw.Center(
                child: pw.Text(
                  user.companyName ?? "",
                  style: pw.TextStyle(
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),

              pw.SizedBox(height: 4),

              pw.Center(
                child: pw.Text(
                  "Sales Statement Report",
                  style: pw.TextStyle(fontSize: 14),
                ),
              ),

              pw.SizedBox(height: 20),

              //---------------------------------------
              // TABLE
              //---------------------------------------
              pw.Table(
                border: pw.TableBorder.all(width: 0.5),

                columnWidths: {
                  0: const pw.FlexColumnWidth(2),
                  1: const pw.FlexColumnWidth(2),
                  2: const pw.FlexColumnWidth(3),
                  3: const pw.FlexColumnWidth(2),
                  4: const pw.FlexColumnWidth(2),
                  5: const pw.FlexColumnWidth(2),
                  6: const pw.FlexColumnWidth(2),
                },

                children: [
                  //---------------------------------------
                  // HEADER ROW
                  //---------------------------------------
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(
                      color: PdfColors.grey300,
                    ),

                    children: _buildHeaderRow(),
                  ),

                  //---------------------------------------
                  // DATA ROWS
                  //---------------------------------------
                  ...salesData.map((sale) {
                    final status = (sale["status"] ?? "Confirmed").toString();

                    final isCancelled = status.toLowerCase() == "cancelled";

                    final grandTotal = (sale["grandTotal"] ?? 0).toDouble();

                    final paidAmount = (sale["paidAmount"] ?? 0).toDouble();

                    final pendingAmount = isCancelled
                        ? 0
                        : (sale["paymentStatus"] == "Partial" ||
                              sale["paymentStatus"] == "Unpaid")
                        ? (sale["dueAmount"] ?? 0).toDouble()
                        : 0;

                    final textColor = isCancelled
                        ? PdfColors.black
                        : PdfColors.black;

                    return pw.TableRow(
                      children: [
                        _cell(sale["invoiceNo"] ?? "", textColor),

                        _cell(_formatDate(sale["invoiceDate"]), textColor),

                        _cell(
                          sale["customerName"] ?? sale["billedTo"] ?? "",
                          textColor,
                        ),

                        _cellRight(grandTotal.toStringAsFixed(2), textColor),

                        _cellRight(paidAmount.toStringAsFixed(2), textColor),

                        _cellRight(pendingAmount.toStringAsFixed(2), textColor),

                        _cell(status, textColor, bold: true),
                      ],
                    );
                  }),
                ],
              ),

              //---------------------------------------
              // SUMMARY
              //---------------------------------------
              pw.SizedBox(height: 20),

              pw.Divider(),

              _summaryTextRow("Total Invoices", totalInvoices.toString()),
              _summaryRow("Total Received", totalReceived),
              _summaryRow("Total Pending", totalPending),
              _summaryRow("Total Sales Amount", totalSalesAmount),

              pw.Divider(),
            ],
          );
        },
      ),
    );

    //---------------------------------------
    // PRINT
    //---------------------------------------

    await Printing.layoutPdf(onLayout: (format) => pdf.save());
  }

  static pw.Widget _summaryTextRow(String title, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 3),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            title,
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11),
          ),
          pw.Text(
            value,
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11),
          ),
        ],
      ),
    );
  }

  //---------------------------------------
  // HEADER CELLS
  //---------------------------------------

  static List<pw.Widget> _buildHeaderRow() {
    return [
      _header("Invoice"),
      _header("Date"),
      _header("Customer"),
      _header("Amount"),
      _header("Received"),
      _header("Pending"),
      _header("Status"),
    ];
  }

  //---------------------------------------
  // HEADER CELL
  //---------------------------------------

  static pw.Widget _header(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(5),

      child: pw.Text(
        text,
        style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
      ),
    );
  }

  //---------------------------------------
  // NORMAL CELL
  //---------------------------------------

  static pw.Widget _cell(String text, PdfColor color, {bool bold = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(5),

      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 9,
          color: color,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }

  //---------------------------------------
  // RIGHT CELL
  //---------------------------------------

  static pw.Widget _cellRight(String text, PdfColor color) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(5),

      child: pw.Align(
        alignment: pw.Alignment.centerRight,

        child: pw.Text(text, style: pw.TextStyle(fontSize: 9, color: color)),
      ),
    );
  }

  //---------------------------------------
  // SUMMARY ROW
  //---------------------------------------

  static pw.Widget _summaryRow(String title, double value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 3),

      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,

        children: [
          pw.Text(
            title,
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11),
          ),

          pw.Text(
            value.toStringAsFixed(2),
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11),
          ),
        ],
      ),
    );
  }

  //---------------------------------------
  // DATE FORMAT
  //---------------------------------------

  static String _formatDate(dynamic date) {
    if (date == null) return "";

    final d = DateTime.parse(date.toString());

    return "${d.day.toString().padLeft(2, '0')}-"
        "${d.month.toString().padLeft(2, '0')}-"
        "${d.year}";
  }
}
