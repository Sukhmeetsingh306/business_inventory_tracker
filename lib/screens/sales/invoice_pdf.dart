// utils/pdf/invoice_pdf_generator.dart
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../api/model/sales_model_api.dart';

class InvoicePdfGenerator {
  static Future<void> generateAndPrintInvoice(SaleModelApi sale) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.all(20),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Header
              _buildHeader(sale),
              pw.SizedBox(height: 20),

              // Business Details
              _buildBusinessDetails(sale),
              pw.Divider(thickness: 1.5),
              pw.SizedBox(height: 10),

              // Invoice Details Row
              _buildInvoiceDetailsRow(sale),
              pw.SizedBox(height: 15),

              // Customer Details
              _buildCustomerDetails(sale),
              pw.SizedBox(height: 15),

              // Items Table
              _buildItemsTable(sale),
              pw.SizedBox(height: 15),

              // Totals
              _buildTotals(sale),
              pw.SizedBox(height: 15),

              // Amount in Words
              _buildAmountInWords(sale),
              pw.SizedBox(height: 15),

              // Tax Summary
              _buildTaxSummary(sale),
              pw.SizedBox(height: 15),

              // Bank Details
              if (sale.bankDetails != null) _buildBankDetails(sale),
              pw.SizedBox(height: 15),

              // Terms & Conditions
              if (sale.termsAndConditions != null)
                _buildTermsAndConditions(sale),

              pw.Spacer(),

              // Signature
              _buildSignature(sale),
            ],
          );
        },
      ),
    );

    // Print the PDF
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'Invoice_${sale.invoiceNo}.pdf',
    );
  }

  static pw.Widget _buildHeader(SaleModelApi sale) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        // Company Logo/Initials
        pw.Container(
          padding: pw.EdgeInsets.all(10),
          decoration: pw.BoxDecoration(
            color: PdfColors.blue900,
            borderRadius: pw.BorderRadius.circular(6),
          ),
          child: pw.Text(
            sale.businessName.substring(0, 3).toUpperCase(),
            style: pw.TextStyle(
              color: PdfColors.white,
              fontSize: 20,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ),

        // Invoice Title
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Text(
              'TAX INVOICE',
              style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              'Duplicate Copy',
              style: pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
            ),
          ],
        ),
      ],
    );
  }

  static pw.Widget _buildBusinessDetails(SaleModelApi sale) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          sale.businessName,
          style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
        ),
        if (sale.businessAddress != null) ...[
          pw.SizedBox(height: 2),
          pw.Text(sale.businessAddress!, style: pw.TextStyle(fontSize: 10)),
        ],
        if (sale.gstin != null) ...[
          pw.SizedBox(height: 2),
          pw.Text('GSTIN: ${sale.gstin}', style: pw.TextStyle(fontSize: 10)),
        ],
      ],
    );
  }

  static pw.Widget _buildInvoiceDetailsRow(SaleModelApi sale) {
    return pw.Row(
      children: [
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              _buildInfoRow('Invoice No', sale.invoiceNo ?? ''),
              pw.SizedBox(height: 4),
              _buildInfoRow(
                'Dated',
                sale.invoiceDate != null
                    ? '${sale.invoiceDate!.day.toString().padLeft(2, '0')}-${sale.invoiceDate!.month.toString().padLeft(2, '0')}-${sale.invoiceDate!.year}'
                    : '',
              ),
            ],
          ),
        ),
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              _buildInfoRow('Place of Supply', sale.placeOfSupply),
              pw.SizedBox(height: 4),
              _buildInfoRow('Reverse Charge', sale.reverseCharge),
            ],
          ),
        ),
      ],
    );
  }

  static pw.Widget _buildInfoRow(String label, String value) {
    return pw.Row(
      children: [
        pw.Text(
          '$label: ',
          style: pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
        ),
        pw.Text(
          value,
          style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
        ),
      ],
    );
  }

  static pw.Widget _buildCustomerDetails(SaleModelApi sale) {
    return pw.Container(
      padding: pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey400),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Billed to:',
            style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 4),
          pw.Text(sale.billedTo, style: pw.TextStyle(fontSize: 10)),
          if (sale.customerAddress != null) ...[
            pw.SizedBox(height: 2),
            pw.Text(sale.customerAddress!, style: pw.TextStyle(fontSize: 9)),
          ],
          if (sale.customerPhone != null) ...[
            pw.SizedBox(height: 2),
            pw.Text(
              'Ph: ${sale.customerPhone}',
              style: pw.TextStyle(fontSize: 9),
            ),
          ],
          if (sale.customerGSTIN != null) ...[
            pw.SizedBox(height: 2),
            pw.Text(
              'GSTIN: ${sale.customerGSTIN}',
              style: pw.TextStyle(fontSize: 9),
            ),
          ],
        ],
      ),
    );
  }

  static pw.Widget _buildItemsTable(SaleModelApi sale) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey400),
      columnWidths: {
        0: pw.FixedColumnWidth(30),
        1: pw.FlexColumnWidth(3),
        2: pw.FixedColumnWidth(40),
        3: pw.FixedColumnWidth(40),
        4: pw.FixedColumnWidth(50),
        5: pw.FixedColumnWidth(35),
        6: pw.FixedColumnWidth(50),
        7: pw.FixedColumnWidth(35),
        8: pw.FixedColumnWidth(50),
        9: pw.FixedColumnWidth(60),
      },
      children: [
        // Header Row
        pw.TableRow(
          decoration: pw.BoxDecoration(color: PdfColors.grey300),
          children: [
            _buildTableHeader('S.N.'),
            _buildTableHeader('Description'),
            _buildTableHeader('HSN/SAC'),
            _buildTableHeader('Qty'),
            _buildTableHeader('Rate'),
            _buildTableHeader('CGST%'),
            _buildTableHeader('CGST Amt'),
            _buildTableHeader('SGST%'),
            _buildTableHeader('SGST Amt'),
            _buildTableHeader('Amount'),
          ],
        ),
        // Item Rows
        ...sale.items.map((item) {
          return pw.TableRow(
            children: [
              _buildTableCell(item.srNo.toString()),
              _buildTableCell(item.description, align: pw.TextAlign.left),
              _buildTableCell(item.hsnSacCode ?? ''),
              _buildTableCell(
                '${item.quantity.toStringAsFixed(item.quantity == item.quantity.toInt() ? 0 : 2)} ${item.unit}',
              ),
              _buildTableCell('₹${item.costRate.toStringAsFixed(2)}'),
              _buildTableCell('${item.cgstRate.toStringAsFixed(1)}%'),
              _buildTableCell('₹${item.cgstAmount.toStringAsFixed(2)}'),
              _buildTableCell('${item.sgstRate.toStringAsFixed(1)}%'),
              _buildTableCell('₹${item.sgstAmount.toStringAsFixed(2)}'),
              _buildTableCell('₹${item.amount.toStringAsFixed(2)}'),
            ],
          );
        }).toList(),
      ],
    );
  }

  static pw.Widget _buildTableHeader(String text) {
    return pw.Padding(
      padding: pw.EdgeInsets.all(4),
      child: pw.Text(
        text,
        textAlign: pw.TextAlign.center,
        style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
      ),
    );
  }

  static pw.Widget _buildTableCell(
    String text, {
    pw.TextAlign align = pw.TextAlign.center,
  }) {
    return pw.Padding(
      padding: pw.EdgeInsets.all(4),
      child: pw.Text(text, textAlign: align, style: pw.TextStyle(fontSize: 8)),
    );
  }

  static pw.Widget _buildTotals(SaleModelApi sale) {
    return pw.Container(
      padding: pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey400),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Column(
        children: [
          _buildTotalRow('Subtotal', sale.subtotal),
          pw.SizedBox(height: 4),
          _buildTotalRow('CGST', sale.totalCGST),
          pw.SizedBox(height: 4),
          _buildTotalRow('SGST', sale.totalSGST),
          pw.Divider(thickness: 1),
          _buildTotalRow('Grand Total', sale.grandTotal, isBold: true),
        ],
      ),
    );
  }

  static pw.Widget _buildTotalRow(
    String label,
    double amount, {
    bool isBold = false,
  }) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(
          label,
          style: pw.TextStyle(
            fontSize: isBold ? 11 : 10,
            fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
          ),
        ),
        pw.Text(
          '₹ ${amount.toStringAsFixed(2)}',
          style: pw.TextStyle(
            fontSize: isBold ? 11 : 10,
            fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
          ),
        ),
      ],
    );
  }

  static pw.Widget _buildAmountInWords(SaleModelApi sale) {
    return pw.Container(
      padding: pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey100,
        border: pw.Border.all(color: PdfColors.grey400),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Text(
        'Rupees ${sale.amountInWords}',
        style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
      ),
    );
  }

  static pw.Widget _buildTaxSummary(SaleModelApi sale) {
    return pw.Container(
      padding: pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey400),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Tax Summary',
            style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'HSN/SAC: ${sale.items.first.hsnSacCode ?? "N/A"}',
                style: pw.TextStyle(fontSize: 9),
              ),
              pw.Text(
                'Tax Rate: ${sale.totalGST > 0 ? (sale.items.first.cgstRate + sale.items.first.sgstRate).toStringAsFixed(0) : "0"}%',
                style: pw.TextStyle(fontSize: 9),
              ),
              pw.Text(
                'Total Tax: ₹${sale.totalGST.toStringAsFixed(2)}',
                style: pw.TextStyle(fontSize: 9),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildBankDetails(SaleModelApi sale) {
    final bank = sale.bankDetails!;
    return pw.Container(
      padding: pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey400),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Bank Details:',
            style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            'Bank: ${bank['bankName'] ?? ""}',
            style: pw.TextStyle(fontSize: 9),
          ),
          pw.Text(
            'Branch: ${bank['branch'] ?? ""}',
            style: pw.TextStyle(fontSize: 9),
          ),
          pw.Text(
            'A/c No: ${bank['accountNumber'] ?? ""}',
            style: pw.TextStyle(fontSize: 9),
          ),
          pw.Text(
            'IFSC: ${bank['ifscCode'] ?? ""}',
            style: pw.TextStyle(fontSize: 9),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildTermsAndConditions(SaleModelApi sale) {
    return pw.Container(
      padding: pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey400),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Terms & Conditions:',
            style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 4),
          ...sale.termsAndConditions!.map(
            (term) => pw.Padding(
              padding: pw.EdgeInsets.only(bottom: 2),
              child: pw.Text(term, style: pw.TextStyle(fontSize: 8)),
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildSignature(SaleModelApi sale) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.end,
      children: [
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Text(
              'for ${sale.businessName}',
              style: pw.TextStyle(fontSize: 9),
            ),
            pw.SizedBox(height: 30),
            pw.Text(
              sale.authorizedSignatory ?? 'Authorized Signatory',
              style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
            ),
          ],
        ),
      ],
    );
  }
}
