import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../../api/model/sale_return_model_api.dart';

class ReturnInvoicePrinter {
  static Future<void> print(SaleReturnModelApi data, dynamic user) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              /// HEADER
              pw.Text(
                user.companyName ?? "",
                style: pw.TextStyle(fontSize: 18),
              ),

              pw.Text("Return Invoice: ${data.returnInvoiceNo}"),
              pw.Text("Original: ${data.originalInvoiceNo}"),
              pw.Text("Customer: ${data.customerName}"),

              pw.SizedBox(height: 10),

              /// ITEMS
              ...data.items.map(
                (item) => pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      "${item.description} (${item.quantity} x ${item.rate})",
                    ),
                    pw.Text("₹${item.returnAmount}"),
                  ],
                ),
              ),

              pw.Divider(),

              pw.Text("Total: ₹${data.totalReturnAmount}"),
              pw.Text("Refund: ₹${data.refundAmount}"),
              pw.Text("Adjusted: ₹${data.adjustedAgainstDue}"),

              pw.SizedBox(height: 10),

              pw.Text("Refund Type: ${data.refundType}"),

              if (data.refundMethod != null)
                pw.Text("Method: ${data.refundMethod}"),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(onLayout: (format) => pdf.save());
  }
}
