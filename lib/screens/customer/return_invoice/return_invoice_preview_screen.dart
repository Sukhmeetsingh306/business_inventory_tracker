import 'dart:ui';
import 'package:flutter/material.dart';
import '../../../../api/model/sale_return_model_api.dart';
import '../../../../api/model/sales_model_api.dart';
import '../../../../utils/fonts/google_fonts_utils.dart';
import '../../../../utils/theme/color/color_theme.dart';
import '../../../../utils/routes/navigation_routes.dart';
import 'return_invoice_printer.dart';

class ReturnInvoicePreviewScreen extends StatelessWidget {
  final SaleReturnModelApi returnData;
  final SaleModelApi? saleData;
  final dynamic user;

  static String routeName(String companyName, String returnId) =>
      '/$companyName/returns/return-preview/$returnId';
  static String routePath(String companyName, String returnId) =>
      '/$companyName/returns/return-preview/$returnId';

  const ReturnInvoicePreviewScreen({
    super.key,
    required this.returnData,
    this.saleData,
    required this.user,
  });

  List<String> _buildReturnTerms() {
    List<String> terms = [];

    terms.add("Returned items have been verified and accepted.");

    if (returnData.adjustedAgainstDue > 0) {
      terms.add(
        "₹${returnData.adjustedAgainstDue.toStringAsFixed(2)} adjusted against previous dues.",
      );
    }

    if (returnData.refundAmount > 0 && returnData.refundMethod != null) {
      terms.add(
        "₹${returnData.refundAmount.toStringAsFixed(2)} refunded via ${returnData.refundMethod}.",
      );
    }

    if (returnData.storeCreditCreated) {
      terms.add("Return amount added to customer store credit.");
    }

    if (returnData.reason != null && returnData.reason!.isNotEmpty) {
      terms.add("Reason: ${returnData.reason}");
    }

    terms.add("Goods once returned cannot be re-issued.");
    terms.add("This is a system-generated return invoice.");

    // print("RETURN ITEMS: ${returnData.items}");
    // print("RETURN ITEMS LENGTH: ${returnData.items.length}");
    // print("RETURN AMOUNT: ${returnData.totalReturnAmount}");

    return terms;
  }

  Widget _buildTermsAndConditions() {
    final terms = _buildReturnTerms();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        googleInterText(
          "Terms & Conditions",
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),

        const SizedBox(height: 8),

        ...terms.map(
          (term) => Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("• "),
                Expanded(
                  child: googleInterText(
                    term,
                    fontSize: 12,
                    color: Colors.grey.shade700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: ColorTheme.color.warehouseBackgroundColor,
        title: googleInterText(
          "Return Invoice Preview",
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: 20,
        ),
        iconTheme: const IconThemeData(color: Colors.transparent),
        elevation: 0,
      ),
      body: Column(
        children: [
          // Invoice Display Area (Paper Effect)
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: _buildInvoiceContent(context),
              ),
            ),
          ),

          // Action Buttons Bottom Bar
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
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
                        await ReturnInvoicePrinter.print(returnData, user);
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Error printing return: $e'),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      }
                    },
                    icon: const Icon(Icons.print),
                    label: const Text('Print Return'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: BorderSide(
                        color: ColorTheme.color.warehouseBackgroundColor,
                      ),
                      foregroundColor:
                          ColorTheme.color.warehouseBackgroundColor,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => pop(context),
                    icon: const Icon(Icons.check),
                    label: const Text('Done'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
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
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row: Logo Box and Title
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: ColorTheme.color.warehouseBackgroundColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: googleInterText(
                  (saleData?.businessName ?? user.companyName ?? "R")
                      .substring(0, 1)
                      .toUpperCase(),
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  googleInterText(
                    'CREDIT NOTE',
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                  googleInterText(
                    'Sales Return Receipt',
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                  googleInterText(
                    'Original Inv: ${returnData.originalInvoiceNo}',
                    fontSize: 11,
                    color: ColorTheme.color.warehouseBackgroundColor,
                    fontWeight: FontWeight.w600,
                  ),
                  googleInterText(
                    returnData.refundAmount > 0 ? "REFUNDED" : "CREDIT ISSUED",
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: returnData.refundAmount > 0
                        ? Colors.green
                        : Colors.orange,
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Business Branding Name
          _buildSection(
            title: saleData?.businessName ?? user.companyName ?? "Your Company",
            content: [],
            isBold: true,
          ),

          const Divider(height: 30, thickness: 1.5),

          // Top Info Row: Return Details
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildInfoRow('Return No', returnData.returnInvoiceNo),
                    _buildInfoRow(
                      'Return Date',
                      '${returnData.createdAt.day.toString().padLeft(2, '0')}-${returnData.createdAt.month.toString().padLeft(2, '0')}-${returnData.createdAt.year}',
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildInfoRow('Refund Type', returnData.refundType),
                    _buildInfoRow(
                      'Original Invoice',
                      returnData.originalInvoiceNo,
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Responsive "Bill From" and "Bill To" sections
          LayoutBuilder(
            builder: (context, constraints) {
              bool isMobile = constraints.maxWidth < 600;

              List<Widget> sections = [
                /// 🔥 BILL FROM (BUSINESS SNAPSHOT)
                Expanded(
                  flex: isMobile ? 0 : 1,
                  child: _buildSection(
                    title: 'Bill From',
                    content: [
                      returnData.businessName ?? user.companyName ?? "",
                      returnData.businessAddress ?? "",
                      if (returnData.gstin != null &&
                          returnData.gstin!.isNotEmpty)
                        'GSTIN: ${returnData.gstin}',
                    ],
                  ),
                ),

                /// 🔹 SPACING
                if (isMobile)
                  const SizedBox(height: 16)
                else
                  const SizedBox(width: 16),

                /// 🔥 CUSTOMER (RETURN FROM)
                Expanded(
                  flex: isMobile ? 0 : 1,
                  child: _buildSection(
                    title: 'Return From (Customer)',
                    content: [
                      returnData.customerName,

                      if (returnData.customerAddress != null &&
                          returnData.customerAddress!.isNotEmpty)
                        returnData.customerAddress!,

                      if (returnData.customerPhone != null &&
                          returnData.customerPhone!.isNotEmpty)
                        'Ph: ${returnData.customerPhone}',

                      if (returnData.customerGSTIN != null &&
                          returnData.customerGSTIN!.isNotEmpty)
                        'GSTIN: ${returnData.customerGSTIN}',
                    ],
                  ),
                ),
              ];

              return isMobile
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: sections,
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: sections,
                    );
            },
          ),

          const SizedBox(height: 25),

          // Items Table
          _buildItemsTable(),

          const SizedBox(height: 20),

          // Summary and Totals
          _buildTotalsSection(),

          const SizedBox(height: 20),

          // Refund / Credit Note info box
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: Colors.blue.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                googleInterText(
                  'Adjustment Details',
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.blue.shade800,
                ),
                const SizedBox(height: 6),
                if (returnData.storeCreditCreated)
                  googleInterText(
                    "• Store Credit has been updated for this customer.",
                    fontSize: 12,
                  ),
                if (returnData.refundMethod != null)
                  googleInterText(
                    "• Refund Method: ${returnData.refundMethod}",
                    fontSize: 12,
                  ),
                if (returnData.reason != null)
                  googleInterText(
                    "• Reason: ${returnData.reason}",
                    fontSize: 12,
                  ),
              ],
            ),
          ),

          const SizedBox(height: 30),

          _buildTermsAndConditions(),

          /// The Dart code is using the `SizedBox` widget with a height of 20 to add some empty space in the user
          /// interface layout. This can be useful for creating spacing between different elements on the screen.
          const SizedBox(height: 20),
          // Authorized Signatory
          Align(
            alignment: Alignment.centerRight,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                googleInterText(
                  'for ${saleData?.businessName ?? user.companyName ?? "Your Company"}',
                  fontSize: 12,
                  color: Colors.grey.shade700,
                ),
                const SizedBox(height: 40),
                googleInterText(
                  'Authorized Signatory',
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          /// THANK YOU NOTE
          Center(
            child: googleInterText(
              "Thank you for your business!",
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade700,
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
        const SizedBox(height: 4),
        ...content
            .where((text) => text.isNotEmpty)
            .map(
              (text) => Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: googleInterText(
                  text,
                  fontSize: 13,
                  color: Colors.grey.shade700,
                  maxLines: 2,
                ),
              ),
            ),
      ],
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          googleInterText(label, fontSize: 11, color: Colors.grey.shade600),
          googleInterText(value, fontSize: 13, fontWeight: FontWeight.w600),
        ],
      ),
    );
  }

  Widget _buildItemsTable() {
    return Table(
      border: TableBorder.all(color: Colors.grey.shade300, width: 1),
      columnWidths: const {
        0: FixedColumnWidth(40),
        1: FlexColumnWidth(3),
        2: FixedColumnWidth(60),
        3: FixedColumnWidth(70),
        4: FixedColumnWidth(85),
      },
      children: [
        TableRow(
          decoration: BoxDecoration(color: Colors.grey.shade100),
          children: [
            _buildTableCell('S.N', isHeader: true),
            _buildTableCell(
              'Item Description',
              isHeader: true,
              align: TextAlign.left,
            ),
            _buildTableCell('Qty', isHeader: true),
            _buildTableCell('Rate', isHeader: true),
            _buildTableCell('Return Amt', isHeader: true),
          ],
        ),
        ...returnData.items.asMap().entries.map((entry) {
          final item = entry.value;
          return TableRow(
            children: [
              _buildTableCell('${entry.key + 1}'),
              _buildTableCell(item.description, align: TextAlign.left),
              _buildTableCell('${item.quantity} ${item.unit}'),
              _buildTableCell('₹${item.rate.toStringAsFixed(2)}'),
              _buildTableCell('₹${item.returnAmount.toStringAsFixed(2)}'),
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
      padding: const EdgeInsets.all(8),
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
    double totalBase = 0;
    double totalCgst = 0;
    double totalSgst = 0;
    double total = 0;

    for (var item in returnData.items) {
      totalBase += item.baseAmount;
      totalCgst += item.cgstAmount;
      totalSgst += item.sgstAmount;
      total += item.returnAmount;
    }

    return Column(
      children: [
        _buildTotalRow('Return Value (Excl. GST)', totalBase),

        _buildTotalRow('CGST', totalCgst),
        _buildTotalRow('SGST', totalSgst),

        _buildTotalRow('Total Return Value', total),

        _buildTotalRow('Adjusted Against Dues', returnData.adjustedAgainstDue),

        const Divider(thickness: 1.5),

        _buildTotalRow(
          'Net Refund Amount',
          returnData.refundAmount,
          isBold: true,
        ),
      ],
    );
  }

  Widget _buildTotalRow(String label, double amount, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          googleInterText(
            label,
            fontSize: isBold ? 15 : 13,
            fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
          ),
          googleInterText(
            '₹ ${amount.toStringAsFixed(2)}',
            fontSize: isBold ? 15 : 13,
            fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
          ),
        ],
      ),
    );
  }
}
