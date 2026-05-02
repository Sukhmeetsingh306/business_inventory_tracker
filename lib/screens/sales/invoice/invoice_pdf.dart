import 'dart:typed_data';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';

import 'package:printing/printing.dart';
import 'package:business_inventory_app/api/model/sales_model_api.dart';

class InvoicePdfGenerator {
  static pw.Font? _regularFont;
  static pw.Font? _boldFont;

  static Future<void> _loadFonts() async {
    if (_regularFont == null || _boldFont == null) {
      _regularFont = await PdfGoogleFonts.interRegular();
      _boldFont = await PdfGoogleFonts.interBold();
    }
  }

  /// Generate and PRINT invoice
  static Future<void> generateAndPrintInvoice(SaleModelApi sale) async {
    await _loadFonts();
    final pdfBytes = await _generatePdfBytes(sale);

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdfBytes,
      name: 'Invoice_${sale.invoiceNo}.pdf',
    );
  }

  /// Generate and SHARE invoice
  static Future<void> generateAndShareInvoice(SaleModelApi sale) async {
    await _loadFonts();
    final pdfBytes = await _generatePdfBytes(sale);

    //    Use Printing.sharePdf - works on all platforms
    await Printing.sharePdf(
      bytes: pdfBytes,
      filename: 'Invoice_${sale.invoiceNo}.pdf',
    );
  }

  /// Generate PDF bytes (shared between print and share)
  static Future<Uint8List> _generatePdfBytes(SaleModelApi sale) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(20),

        /// ✅ HEADER ON EVERY PAGE
        header: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              _buildHeader(sale),
              pw.SizedBox(height: 8),
              pw.Divider(thickness: 1),
            ],
          );
        },

        /// ✅ FOOTER ON EVERY PAGE
        footer: (context) {
          return pw.Column(
            children: [
              pw.Divider(),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'Invoice from Inventory Manager',
                    style: _getTextStyle(fontSize: 8, color: PdfColors.grey700),
                  ),
                  pw.Text(
                    'Page ${context.pageNumber} of ${context.pagesCount}',
                    style: _getTextStyle(fontSize: 8),
                  ),
                ],
              ),
            ],
          );
        },

        /// ✅ BODY (AUTO SPLIT)
        build: (context) => [
          _buildBusinessDetails(sale),
          pw.SizedBox(height: 10),

          _buildInvoiceDetailsRow(sale),
          pw.SizedBox(height: 15),

          _buildDetailsTable(sale),
          pw.SizedBox(height: 15),

          /// 🔥 IMPORTANT: TABLE SPLITS AUTOMATICALLY
          _buildItemsTable(sale),

          pw.SizedBox(height: 15),

          /// 🔥 KEEP THESE AFTER TABLE → WILL GO TO LAST PAGE
          _buildTotals(sale),
          pw.SizedBox(height: 10),

          _buildAmountInWords(sale),
          pw.SizedBox(height: 10),

          if (sale.bankDetails != null) _buildBankDetails(sale),

          pw.SizedBox(height: 15),

          /// ✅ SIGNATURE ONLY ON LAST PAGE
          _buildTermsAndAuthority(sale),

          pw.SizedBox(height: 10),

          pw.Center(
            child: pw.Text(
              'Thank you for your business',
              style: _getTextStyle(fontSize: 10),
            ),
          ),
        ],
      ),
    );

    return pdf.save();
  }

  // invoice_pdf.dart

  //    Build Business and Customer Details as Table
  static pw.Widget _buildDetailsTable(SaleModelApi sale) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey400),
      columnWidths: {0: pw.FlexColumnWidth(1), 1: pw.FlexColumnWidth(1)},
      children: [
        //    Header Row
        pw.TableRow(
          decoration: pw.BoxDecoration(color: PdfColors.grey300),
          children: [
            _buildTableHeader('Bill From:'),
            _buildTableHeader('Bill To:'),
          ],
        ),

        //    Content Row
        pw.TableRow(
          children: [_buildDealerDetail(sale), _buildCustomerDetails(sale)],
        ),
      ],
    );
  }

  //    Build Table Header Cell
  static pw.Widget _buildTableHeader(String text) {
    return pw.Padding(
      padding: pw.EdgeInsets.all(8),
      child: pw.Text(
        text,
        style: _getTextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
      ),
    );
  }

  static pw.Widget _buildDealerDetail(SaleModelApi sale) {
    return pw.Padding(
      padding: pw.EdgeInsets.all(8),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          // Business Name
          pw.Text(
            sale.businessName,
            style: _getTextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
          ),

          // Address
          if (sale.businessAddress != null &&
              sale.businessAddress!.isNotEmpty) ...[
            pw.SizedBox(height: 3),
            pw.Text(
              "Address: ${sale.businessAddress!}",
              style: _getTextStyle(fontSize: 9),
              maxLines: 3,
            ),
          ],

          // State
          if (sale.businessState != null && sale.businessState!.isNotEmpty) ...[
            pw.SizedBox(height: 2),
            pw.Text(
              'State: ${sale.businessState}',
              style: _getTextStyle(fontSize: 9),
            ),
          ],
          if (sale.partyPAN != null && sale.partyPAN!.isNotEmpty) ...[
            pw.SizedBox(height: 2),
            pw.Text('PAN: ${sale.partyPAN}', style: _getTextStyle(fontSize: 9)),
          ],
          // GSTIN
          if (sale.gstin != null) ...[
            pw.SizedBox(height: 2),
            pw.Text('GSTIN: ${sale.gstin}', style: _getTextStyle(fontSize: 10)),
          ], // Company Description
          // PAN
        ],
      ),
    );
  }

  //    Build Customer Details Cell
  static pw.Widget _buildCustomerDetails(SaleModelApi sale) {
    return pw.Padding(
      padding: pw.EdgeInsets.all(8),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          // Customer Name
          pw.Text(
            sale.customerName ?? sale.billedTo,
            style: _getTextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
          ),

          // Address
          if (sale.customerAddress != null &&
              sale.customerAddress!.isNotEmpty) ...[
            pw.SizedBox(height: 3),
            pw.Text(
              "Address: ${sale.customerAddress!}",
              style: _getTextStyle(fontSize: 9),
              maxLines: 3,
            ),
          ],

          // Phone
          if (sale.customerPhone != null && sale.customerPhone!.isNotEmpty) ...[
            pw.SizedBox(height: 2),
            pw.Text(
              'Phone: ${sale.customerPhone}',
              style: _getTextStyle(fontSize: 9),
            ),
          ],

          // Email
          if (sale.customerEmail != null && sale.customerEmail!.isNotEmpty) ...[
            pw.SizedBox(height: 2),
            pw.Text(
              'Email: ${sale.customerEmail}',
              style: _getTextStyle(fontSize: 9),
            ),
          ],

          // Payment Method
          if (sale.paymentMethod != null && sale.paymentMethod!.isNotEmpty) ...[
            pw.SizedBox(height: 2),
            pw.Text(
              'Payment: ${sale.paymentMethod}',
              style: _getTextStyle(fontSize: 9),
            ),
          ],
          // GSTIN
          if (sale.customerGSTIN != null && sale.customerGSTIN!.isNotEmpty) ...[
            pw.SizedBox(height: 2),
            pw.Text(
              'GSTIN: ${sale.customerGSTIN}',
              style: _getTextStyle(fontSize: 9),
            ),
          ],
        ],
      ),
    );
  }

  static pw.TextStyle _getTextStyle({
    double fontSize = 10,
    pw.FontWeight fontWeight = pw.FontWeight.normal,
    PdfColor? color,
  }) {
    return pw.TextStyle(
      font: fontWeight == pw.FontWeight.bold ? _boldFont : _regularFont,
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
    );
  }

  // Example:
  static pw.Widget _buildHeader(SaleModelApi sale) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Container(
          padding: pw.EdgeInsets.all(10),
          decoration: pw.BoxDecoration(
            color: PdfColors.blue900,
            borderRadius: pw.BorderRadius.circular(6),
          ),
          child: pw.Text(
            sale.businessName.substring(0, 3).toUpperCase(),
            style: _getTextStyle(
              fontSize: 20,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.white,
            ),
          ),
        ),
        pw.Text(
          sale.businessName,
          style: _getTextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
        ),
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Text(
              'TAX INVOICE',
              style: _getTextStyle(
                fontSize: 12,
                fontWeight: pw.FontWeight.normal,
              ),
            ),
            pw.SizedBox(height: 4),
            if (sale.status == 'Cancelled')
              pw.Text(
                'CANCELLED SALE BILL',
                style: _getTextStyle(
                  fontSize: 12,
                  fontWeight: pw.FontWeight.normal,
                ),
              ),
            // pw.Text(
            //   'Duplicate Copy',
            //   style: _getTextStyle(fontSize: 10, color: PdfColors.grey700),
            // ),
          ],
        ),
      ],
    );
  }

  static pw.Widget _buildBusinessDetails(SaleModelApi sale) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        // pw.Text(
        //   sale.businessName,
        //   style: _getTextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
        // ),
        // if (sale.businessAddress != null) ...[
        //   pw.SizedBox(height: 2),
        //   pw.Text(sale.businessAddress!, style: _getTextStyle(fontSize: 10)),
        // ],
        if (sale.businessDescription != null &&
            sale.businessDescription!.isNotEmpty) ...[
          pw.SizedBox(height: 3),
          pw.Text(
            sale.businessDescription!,
            style: _getTextStyle(fontSize: 9, color: PdfColors.grey700),
            maxLines: 2,
          ),
        ],
        // Phone
        if (sale.partyMobileNo != null && sale.partyMobileNo!.isNotEmpty) ...[
          pw.SizedBox(height: 2),
          pw.Text(
            'Phone: ${sale.partyMobileNo}',
            style: _getTextStyle(fontSize: 9),
          ),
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
              _buildInfoRow('Place of Supply', sale.placeOfSupply!),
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
          style: _getTextStyle(fontSize: 9, color: PdfColors.grey700),
        ),
        pw.Text(
          value,
          style: _getTextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
        ),
      ],
    );
  }

  static pw.Widget _buildItemsTable(SaleModelApi sale) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey400),
      columnWidths: {
        0: pw.FixedColumnWidth(30),
        1: pw.FlexColumnWidth(3),
        2: pw.FixedColumnWidth(47),
        3: pw.FixedColumnWidth(50),
        4: pw.FixedColumnWidth(55),
        5: pw.FixedColumnWidth(40),
        6: pw.FixedColumnWidth(55),
        7: pw.FixedColumnWidth(40),
        8: pw.FixedColumnWidth(55),
        9: pw.FixedColumnWidth(70),
      },
      children: [
        pw.TableRow(
          decoration: pw.BoxDecoration(color: PdfColors.grey300),
          children: [
            _buildTableHeaderBill('S.No.'),
            _buildTableHeaderBill('Particulars'),
            _buildTableHeaderBill('HSN/SAC'),
            _buildTableHeaderBill('Qty'),
            _buildTableHeaderBill('Rate'),
            _buildTableHeaderBill('CGST%'),
            _buildTableHeaderBill('CGST Amt'),
            _buildTableHeaderBill('SGST%'),
            _buildTableHeaderBill('SGST Amt'),
            _buildTableHeaderBill('Amount'),
          ],
        ),
        ...sale.items.map((item) {
          return pw.TableRow(
            children: [
              _buildTableCell(item.srNo.toString()),
              _buildTableCell(item.description, align: pw.TextAlign.left),
              _buildTableCell(item.hsnSacCode ?? ''),
              _buildTableCell(
                '${item.quantity.toStringAsFixed(item.quantity == item.quantity.toInt() ? 0 : 2)} ${item.unit}',
              ),
              _buildTableCell(
                'Rs.${item.costRate.toStringAsFixed(2)}',
              ), //    Changed ₹ to Rs.
              _buildTableCell('${item.cgstRate.toStringAsFixed(1)}%'),
              _buildTableCell(
                'Rs.${item.cgstAmount.toStringAsFixed(2)}',
              ), //    Changed ₹ to Rs.
              _buildTableCell('${item.sgstRate.toStringAsFixed(1)}%'),
              _buildTableCell(
                'Rs.${item.sgstAmount.toStringAsFixed(2)}',
              ), //    Changed ₹ to Rs.
              _buildTableCell(
                'Rs.${item.amount.toStringAsFixed(2)}',
              ), //    Changed ₹ to Rs.
            ],
          );
        }).toList(),
      ],
    );
  }

  static pw.Widget _buildTableHeaderBill(String text) {
    return pw.Padding(
      padding: pw.EdgeInsets.all(4),
      child: pw.Text(
        text,
        textAlign: pw.TextAlign.center,
        style: _getTextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
      ),
    );
  }

  static pw.Widget _buildTableCell(
    String text, {
    pw.TextAlign align = pw.TextAlign.center,
  }) {
    return pw.Padding(
      padding: pw.EdgeInsets.all(4),
      child: pw.Text(text, textAlign: align, style: _getTextStyle(fontSize: 8)),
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
          style: _getTextStyle(
            fontSize: isBold ? 11 : 10,
            fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
          ),
        ),
        pw.Text(
          'Rs. ${amount.toStringAsFixed(2)}', //    Changed ₹ to Rs.
          style: _getTextStyle(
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
      child: pw.Row(
        children: [
          pw.Text(
            'Rupees ${sale.amountInWords}',
            style: _getTextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
          ),
        ],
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
            style: _getTextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'HSN/SAC: ${sale.items.first.hsnSacCode ?? "N/A"}',
                style: _getTextStyle(fontSize: 9),
              ),
              pw.Text(
                'Tax Rate: ${sale.totalGST > 0 ? (sale.items.first.cgstRate + sale.items.first.sgstRate).toStringAsFixed(0) : "0"}%',
                style: _getTextStyle(fontSize: 9),
              ),
              pw.Text(
                'Total Tax: Rs.${sale.totalGST.toStringAsFixed(2)}', //    Changed ₹ to Rs.
                style: _getTextStyle(fontSize: 9),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildBankDetails(SaleModelApi sale) {
    final bank = sale.bankDetails;

    if (bank == null) {
      return pw.SizedBox();
    }

    return pw.Container(
      padding: pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey400),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          // Header
          pw.Text(
            'Bank Details:',
            style: _getTextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),

          // ✅ Row 1: Bank and Branch
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              // Bank Name
              pw.Expanded(
                child: pw.Text(
                  'Bank: ${bank['bankName'] ?? "N/A"}',
                  style: _getTextStyle(fontSize: 9),
                ),
              ),
              pw.SizedBox(width: 10),
              // Branch
              pw.Expanded(
                child: pw.Text(
                  'Branch: ${bank['bankBranch'] ?? "N/A"}',
                  style: _getTextStyle(fontSize: 9),
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 3),

          // ✅ Row 2: Account and IFSC
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              // Account Number
              pw.Expanded(
                child: pw.Text(
                  'A/c No: ${bank['accountNumber'] ?? "N/A"}',
                  style: _getTextStyle(fontSize: 9),
                ),
              ),
              pw.SizedBox(width: 10),
              // IFSC
              pw.Expanded(
                child: pw.Text(
                  'IFSC: ${bank['ifscCode'] ?? "N/A"}',
                  style: _getTextStyle(fontSize: 9),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildTermsAndAuthority(SaleModelApi sale) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey400),
      columnWidths: {0: pw.FlexColumnWidth(1), 1: pw.FlexColumnWidth(1)},
      children: [
        pw.TableRow(
          decoration: pw.BoxDecoration(color: PdfColors.grey300),
          children: [
            _buildTableHeader('Terms & Conditions'),
            _buildTableHeader('Signature'),
          ],
        ),

        pw.TableRow(
          children: [_buildTermsAndConditions(sale), _buildSignature(sale)],
        ),
      ],
    );
  }

  static pw.Widget _buildTermsAndConditions(SaleModelApi sale) {
    return pw.Padding(
      padding: pw.EdgeInsets.all(8),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          // pw.Text(
          //   'Terms & Conditions:',
          //   style: _getTextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
          // ),
          pw.SizedBox(height: 4),
          ...sale.termsAndConditions!.map(
            (term) => pw.Padding(
              padding: pw.EdgeInsets.only(bottom: 2),
              child: pw.Text(term, style: _getTextStyle(fontSize: 8)),
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildSignature(SaleModelApi sale) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        pw.Padding(
          padding: pw.EdgeInsets.symmetric(horizontal: 8),
          child: pw.Text(
            "Receiver's Signature:",
            style: _getTextStyle(
              fontSize: 10,
              fontWeight: pw.FontWeight.normal,
            ),
          ),
        ),
        pw.SizedBox(height: 12),
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            pw.Container(width: 200, height: 1, color: PdfColors.grey300),
            pw.Container(width: 80, height: 1, color: PdfColors.grey300),
          ],
        ),
        pw.SizedBox(height: 5),
        pw.Padding(
          padding: pw.EdgeInsets.symmetric(horizontal: 8),
          child: pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Text(
              'for ${sale.businessName}',
              style: _getTextStyle(
                fontSize: 12,
                fontWeight: pw.FontWeight.normal,
              ),
            ),
          ),
        ),

        pw.SizedBox(height: 22),
        pw.Padding(
          padding: pw.EdgeInsets.symmetric(horizontal: 8),
          child: pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Text(
              sale.authorizedSignatory ?? 'Authorized Signatory',
              style: _getTextStyle(
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
        ),
        pw.SizedBox(height: 2),
      ],
    );
  }

  // //    Update share method
  // static Future<void> generateAndShareInvoice(SaleModelApi sale) async {
  //   await _loadFonts(); //    Load fonts first

  //   final pdf = await _generatePdfDocument(sale);
  //   final pdfBytes = await pdf.save();

  //   if (kIsWeb) {
  //     await Printing.sharePdf(
  //       bytes: pdfBytes,
  //       filename: 'Invoice_${sale.invoiceNo}.pdf',
  //     );
  //   } else {
  //     final output = await getTemporaryDirectory();
  //     final fileName =
  //         'Invoice_${sale.invoiceNo}_${DateTime.now().millisecondsSinceEpoch}.pdf';
  //     final file = File('${output.path}/$fileName');

  //     await file.writeAsBytes(pdfBytes);

  //     final params = ShareParams(
  //       text:
  //           'Please find attached invoice #${sale.invoiceNo} for ${sale.billedTo}.\n\nTotal Amount: ₹${sale.grandTotal.toStringAsFixed(2)}\nPayment Status: ${sale.paymentStatus}',
  //       subject: 'Invoice #${sale.invoiceNo}',
  //       files: [XFile(file.path)],
  //     );

  //     final result = await SharePlus.instance.share(params);

  //     if (result.status == ShareResultStatus.success) {
  //       //   print('Thank you for sharing the picture!');
  //     }
  //   }
  // }

  // static Future<pw.Document> _generatePdfDocument(SaleModelApi sale) async {
  //   final pdf = pw.Document();

  //   pdf.addPage(
  //     pw.Page(
  //       pageFormat: PdfPageFormat.a4,
  //       margin: pw.EdgeInsets.all(20),
  //       build: (pw.Context context) {
  //         return pw.Column(
  //           crossAxisAlignment: pw.CrossAxisAlignment.start,
  //           children: [
  //             _buildHeader(sale),
  //             pw.SizedBox(height: 20),
  //             _buildBusinessDetails(sale),
  //             pw.Divider(thickness: 1.5),
  //             pw.SizedBox(height: 10),
  //             _buildInvoiceDetailsRow(sale),
  //             pw.SizedBox(height: 15),
  //             _buildCustomerDetails(sale),
  //             pw.SizedBox(height: 15),
  //             _buildItemsTable(sale),
  //             pw.SizedBox(height: 15),
  //             _buildTotals(sale),
  //             pw.SizedBox(height: 15),
  //             _buildAmountInWords(sale),
  //             pw.SizedBox(height: 15),
  //             _buildTaxSummary(sale),
  //             pw.SizedBox(height: 15),
  //             if (sale.bankDetails != null) _buildBankDetails(sale),
  //             pw.SizedBox(height: 15),
  //             if (sale.termsAndConditions != null)
  //               _buildTermsAndConditions(sale),
  //             pw.Spacer(),
  //             _buildSignature(sale),
  //           ],
  //         );
  //       },
  //     ),
  //   );

  //   return pdf;
  // }
}
