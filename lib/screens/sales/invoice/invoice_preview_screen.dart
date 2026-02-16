// screens/sales/invoice_preview_screen.dart
import 'package:flutter/material.dart';

import '../../../api/model/login_model_api.dart';
import '../../../api/model/sales_model_api.dart';
import '../../../utils/fonts/google_fonts_utils.dart';
import '../../../utils/routes/navigation_routes.dart';
import '../../../utils/theme/color/color_theme.dart';
import 'invoice_pdf.dart';

class InvoicePreviewScreen extends StatelessWidget {
  final LoginModelApi user;
  final SaleModelApi sale;

  static String routeName(String companyName) =>
      '/$companyName/sales/invoice-preview';
  static String routePath(String companyName) =>
      '/$companyName/sales/invoice-preview';

  const InvoicePreviewScreen({
    super.key,
    required this.user,
    required this.sale,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: ColorTheme.color.warehouseBackgroundColor,
        title: googleInterText(
          "Invoice Preview",
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: 20,
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
      ),
      body: Column(
        children: [
          // Invoice Display Area
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: _buildInvoiceContent(context),
              ),
            ),
          ),

          // Action Buttons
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
                        await InvoicePdfGenerator.generateAndPrintInvoice(sale);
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

  Widget _buildInvoiceContent(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with Company Logo/Name
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Company Logo/Name
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: ColorTheme.color.warehouseBackgroundColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: googleInterText(
                  sale.businessName.substring(0, 1).toUpperCase(),
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),

              // Invoice Title
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  googleInterText(
                    'TAX INVOICE',
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                  googleInterText(
                    'Duplicate Copy',
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                  if (sale.status == 'Confirmed')
                    googleInterText(
                      'Confirmed Sale Bill',
                      fontSize: 12,
                      color: ColorTheme.color.greenColor,
                    ),
                  if (sale.status == 'Cancelled')
                    googleInterText(
                      'Cancelled Sale Bill',
                      fontSize: 12,
                      color: ColorTheme.color.deleteColor,
                    ),
                  if (sale.status == 'Draft')
                    googleInterText(
                      'Drafted Sale Bill',
                      fontSize: 12,
                      color: ColorTheme.color.deleteColor,
                    ),
                ],
              ),
            ],
          ),

          SizedBox(height: 20),

          // Business Details
          _buildSection(
            title: sale.businessName,
            content: [
              if (sale.partyMobileNo != null) 'Ph: ${sale.partyMobileNo}',
              if (sale.businessDescription != null) sale.businessDescription!,
            ],
            isBold: true,
          ),

          Divider(height: 30, thickness: 1.5),

          // Invoice Details Row
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildInfoRow('Invoice No', sale.invoiceNo ?? ''),
                    _buildInfoRow(
                      'Dated',
                      sale.invoiceDate != null
                          ? '${sale.invoiceDate!.day.toString().padLeft(2, '0')}-${sale.invoiceDate!.month.toString().padLeft(2, '0')}-${sale.invoiceDate!.year}'
                          : '',
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildInfoRow('Place of Supply', sale.placeOfSupply!),
                    _buildInfoRow('Reverse Charge', sale.reverseCharge),
                  ],
                ),
              ),
            ],
          ),

          SizedBox(height: 20),

          LayoutBuilder(
            builder: (context, constraints) {
              // If width is less than 600px, stack vertically
              if (constraints.maxWidth < 600) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSection(
                      title: 'Bill From',
                      content: [
                        // sale.businessName,
                        if (sale.businessAddress != null) sale.businessAddress!,
                        if (sale.businessState != null)
                          'State: ${sale.businessState}',
                        if (sale.gstin != null) 'GSTIN: ${sale.gstin}',
                        if (sale.partyPAN != null) 'PAN: ${sale.partyPAN}',
                      ],
                    ),
                    SizedBox(height: 16),
                    _buildSection(
                      title: 'Bill To',
                      content: [
                        sale.billedTo,
                        if (sale.customerAddress != null) sale.customerAddress!,
                        if (sale.customerPhone != null)
                          'Ph: ${sale.customerPhone}',
                        if (sale.customerEmail != null)
                          'Email: ${sale.customerEmail}',
                        if (sale.customerGSTIN != null)
                          'GSTIN: ${sale.customerGSTIN}',
                        if (sale.paymentMethod != null)
                          'Payment: ${sale.paymentMethod}',
                      ],
                    ),
                  ],
                );
              }

              // Otherwise, show side by side
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 1,
                    child: _buildSection(
                      title: 'Bill From',
                      content: [
                        sale.businessName,
                        if (sale.businessAddress != null) sale.businessAddress!,
                        if (sale.businessState != null)
                          'State: ${sale.businessState}',
                        if (sale.gstin != null) 'GSTIN: ${sale.gstin}',
                        if (sale.partyPAN != null) 'PAN: ${sale.partyPAN}',
                        if (sale.partyMobileNo != null)
                          'Ph: ${sale.partyMobileNo}',
                      ],
                    ),
                  ),
                  SizedBox(width: 16),
                  Expanded(
                    flex: 1,
                    child: _buildSection(
                      title: 'Bill To',
                      content: [
                        sale.billedTo,
                        if (sale.customerAddress != null) sale.customerAddress!,
                        if (sale.customerPhone != null)
                          'Ph: ${sale.customerPhone}',
                        if (sale.customerEmail != null)
                          'Email: ${sale.customerEmail}',
                        if (sale.customerGSTIN != null)
                          'GSTIN: ${sale.customerGSTIN}',
                        if (sale.paymentMethod != null)
                          'Payment: ${sale.paymentMethod}',
                      ],
                    ),
                  ),
                ],
              );
            },
          ),

          SizedBox(height: 20),

          // Items Table
          _buildItemsTable(),

          SizedBox(height: 20),

          // Totals Section
          _buildTotalsSection(),

          SizedBox(height: 20),

          // Amount in Words
          Container(
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: googleInterText(
              'Rupees ${sale.amountInWords}',
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),

          SizedBox(height: 20),

          // Bank Details
          if (sale.bankDetails != null) _buildBankDetails(),

          SizedBox(height: 20),

          // Terms & Conditions
          if (sale.termsAndConditions != null) _buildTermsAndConditions(),

          SizedBox(height: 30),

          // Signature
          Align(
            alignment: Alignment.centerRight,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                googleInterText(
                  'for ${sale.businessName}',
                  fontSize: 12,
                  color: Colors.grey.shade700,
                ),
                SizedBox(height: 40),
                googleInterText(
                  sale.authorizedSignatory ?? 'Authorized Signatory',
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection({
    required String title,
    required List<String> content,
    bool isBold = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        googleInterText(
          title,
          fontSize: isBold ? 16 : 14,
          fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
        ),
        SizedBox(height: 4),
        ...content
            .where((text) => text.isNotEmpty)
            .map(
              (text) => Padding(
                padding: EdgeInsets.only(
                  bottom: 2,
                ), //    Add spacing between lines
                child: googleInterText(
                  text,
                  fontSize: 13,
                  color: Colors.grey.shade700,
                  maxLines: 3, //    Allow text to wrap
                  overflow: TextOverflow.ellipsis, //    Handle very long text
                ),
              ),
            ),
      ],
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.only(bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          googleInterText(label, fontSize: 12, color: Colors.grey.shade600),
          SizedBox(height: 2),
          googleInterText(
            value,
            fontSize: 13,
            fontWeight: FontWeight.w600,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildBankInfo(String label, String value) {
    return Padding(
      padding: EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          googleInterText(
            '$label: ',
            fontSize: 13,
            color: Colors.grey.shade600,
          ),
          googleInterText(value, fontSize: 13, fontWeight: FontWeight.w600),
        ],
      ),
    );
  }

  Widget _buildItemsTable() {
    return Table(
      border: TableBorder.all(color: Colors.grey.shade300, width: 1),
      columnWidths: {
        0: FixedColumnWidth(40),
        1: FlexColumnWidth(3),
        2: FixedColumnWidth(50),
        3: FixedColumnWidth(60),
        4: FixedColumnWidth(80),
      },
      children: [
        // Header Row
        TableRow(
          decoration: BoxDecoration(color: Colors.grey.shade200),
          children: [
            _buildTableCell('S.N.', isHeader: true),
            _buildTableCell('Description', isHeader: true),
            _buildTableCell('Qty', isHeader: true),
            _buildTableCell('Rate', isHeader: true),
            _buildTableCell('Amount', isHeader: true),
          ],
        ),
        // Item Rows
        ...sale.items.asMap().entries.map((entry) {
          final item = entry.value;
          return TableRow(
            children: [
              _buildTableCell('${entry.key + 1}'),
              _buildTableCell(item.description, align: TextAlign.left),
              _buildTableCell(
                '${item.quantity.toStringAsFixed(item.quantity == item.quantity.toInt() ? 0 : 2)} ${item.unit}',
              ),
              _buildTableCell('₹${item.costRate.toStringAsFixed(2)}'),
              _buildTableCell('₹${item.amount.toStringAsFixed(2)}'),
            ],
          );
        }),
      ],
    );
  }

  Widget _buildTableCell(
    String text, {
    bool isHeader = false,
    TextAlign align = TextAlign.center,
  }) {
    return Padding(
      padding: EdgeInsets.all(8),
      child: Text(
        text,
        textAlign: align,
        style: TextStyle(
          fontSize: isHeader ? 12 : 11,
          fontWeight: isHeader ? FontWeight.bold : FontWeight.normal,
        ),
      ),
    );
  }

  Widget _buildTotalsSection() {
    return Column(
      children: [
        _buildTotalRow('Subtotal', sale.subtotal),
        _buildTotalRow('CGST', sale.totalCGST),
        _buildTotalRow('SGST', sale.totalSGST),
        Divider(thickness: 1.5),
        _buildTotalRow('Grand Total', sale.grandTotal, isBold: true),
      ],
    );
  }

  Widget _buildTotalRow(String label, double amount, {bool isBold = false}) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          googleInterText(
            label,
            fontSize: isBold ? 16 : 14,
            fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
          ),
          googleInterText(
            '₹ ${amount.toStringAsFixed(2)}',
            fontSize: isBold ? 16 : 14,
            fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
          ),
        ],
      ),
    );
  }

  Widget _buildBankDetails() {
    final bank = sale.bankDetails!;
    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          googleInterText(
            'Bank Details:',
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
          SizedBox(height: 6),
          _buildBankInfo('Bank Name', bank['bankName'] ?? ''),
          _buildBankInfo('Branch', bank['bankBranch'] ?? ''),
          _buildBankInfo('Account No', bank['accountNumber'] ?? ''),
          _buildBankInfo('IFSC Code', bank['ifscCode'] ?? ''),
        ],
      ),
    );
  }

  Widget _buildTermsAndConditions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        googleInterText(
          'Terms & Conditions:',
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        SizedBox(height: 6),
        ...sale.termsAndConditions!.map(
          (term) => Padding(
            padding: EdgeInsets.only(bottom: 4),
            child: googleInterText(
              term,
              fontSize: 11,
              color: Colors.grey.shade700,
            ),
          ),
        ),
      ],
    );
  }
}
