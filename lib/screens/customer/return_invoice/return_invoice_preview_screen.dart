import 'dart:ui';
import 'package:flutter/material.dart';
import '../../../api/model/sale_return_model_api.dart';
import '../../../api/model/sales_model_api.dart';
import '../../../utils/fonts/google_fonts_utils.dart';
import '../../../utils/theme/color/color_theme.dart';
import '../../../utils/routes/navigation_routes.dart';
import 'return_invoice_printer.dart';

class ReturnInvoicePreviewScreen extends StatelessWidget {
  final SaleReturnModelApi returnData;
  final SaleModelApi? saleData; // ✅ ADD
  final dynamic user;

  static String routeName(String companyName) =>
      '/$companyName/returns/return-preview';
  static String routePath(String companyName) =>
      '/$companyName/returns/return-preview';

  const ReturnInvoicePreviewScreen({
    super.key,
    required this.returnData,
    required this.saleData,
    required this.user,
  });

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
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
      ),
      body: Column(
        children: [
          // Invoice Display Area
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

          // Action Buttons (Matching Sales Invoice)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 4,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      try {
                        ReturnInvoicePrinter.print(returnData, user);
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Error printing return invoice: $e',
                              ),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      }
                    },
                    icon: const Icon(Icons.print),
                    label: googleInterText(
                      'Print Return',
                      fontWeight: FontWeight.w600,
                    ),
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
                    icon: const Icon(Icons.check, color: Colors.white),
                    label: googleInterText(
                      'Done',
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      backgroundColor:
                          ColorTheme.color.warehouseBackgroundColor,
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
          // Header with Company Logo/Name
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Company Logo/Name
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: ColorTheme.color.warehouseBackgroundColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: googleInterText(
                  saleData?.businessName ??
                      user.companyName.substring(0, 1).toUpperCase() ??
                      'R',
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),

              // Return Invoice Title
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  googleInterText(
                    'RETURN INVOICE',
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                  googleInterText(
                    'Return Receipt',
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Company Details
          _buildSection(
            title: saleData?.businessName ?? user.companyName ?? 'Your Company',
            content: [
              saleData?.businessAddress ?? '',
              if (saleData?.gstin != null) 'GSTIN: ${saleData!.gstin}',
            ],
            isBold: true,
          ),

          const Divider(height: 30, thickness: 1.5),

          // Invoice Details Row
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildInfoRow(
                      'Return Invoice No',
                      returnData.returnInvoiceNo,
                    ),
                    _buildInfoRow(
                      'Return Date',
                      returnData.createdAt != null
                          ? '${returnData.createdAt.day.toString().padLeft(2, '0')}-${returnData.createdAt.month.toString().padLeft(2, '0')}-${returnData.createdAt.year}'
                          : '',
                    ),
                    _buildInfoRow(
                      'Original Invoice',
                      returnData.originalInvoiceNo,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildInfoRow('Customer', returnData.customerName),
                    _buildInfoRow('Refund Type', returnData.refundType),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Bill To Section
          _buildSection(
            title: 'Customer Details',
            content: [
              saleData?.customerName ?? returnData.customerName,
              saleData?.customerAddress ?? '',
              if (saleData?.customerPhone != null)
                'Ph: ${saleData!.customerPhone}',
              if (saleData?.customerGSTIN != null)
                'GSTIN: ${saleData!.customerGSTIN}',
            ],
          ),

          const SizedBox(height: 20),

          // Items Table Header
          googleInterText(
            'Returned Items (${returnData.items.length})',
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: ColorTheme.color.warehouseBackgroundColor,
          ),

          const SizedBox(height: 12),

          // Items Table
          _buildItemsTable(),

          const SizedBox(height: 20),

          // Totals Section
          _buildTotalsSection(),

          const SizedBox(height: 20),

          // Refund Information
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.orange.shade50,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: Colors.orange.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                googleInterText(
                  'Refund Information',
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.orange.shade800,
                ),
                const SizedBox(height: 8),
                _buildInfoRow('Refund Type', returnData.refundType),
                if (returnData.refundMethod != null)
                  _buildInfoRow('Refund Method', returnData.refundMethod!),
                if (returnData.storeCreditCreated)
                  _buildInfoRow('Store Credit', 'Created', color: Colors.green),
                if (returnData.reason != null)
                  _buildInfoRow(
                    'Reason',
                    returnData.reason!,
                    color: Colors.orange,
                  ),
              ],
            ),
          ),

          const SizedBox(height: 30),

          // Signature
          Align(
            alignment: Alignment.centerRight,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                googleInterText(
                  'for ${user.companyName ?? 'Your Company'}',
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
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
      ],
    );
  }

  Widget _buildInfoRow(String label, String value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          googleInterText(label, fontSize: 12, color: Colors.grey.shade600),
          const SizedBox(height: 2),
          googleInterText(
            value,
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: color,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildItemsTable() {
    return Table(
      border: TableBorder.all(color: Colors.grey.shade300, width: 1),
      columnWidths: {
        0: const FixedColumnWidth(40),
        1: const FlexColumnWidth(3),
        2: const FixedColumnWidth(60),
        3: const FixedColumnWidth(70),
        4: const FixedColumnWidth(80),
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
        ...returnData.items.asMap().entries.map((entry) {
          final item = entry.value;
          return TableRow(
            children: [
              _buildTableCell('${entry.key + 1}'),
              _buildTableCell(item.description ?? '', align: TextAlign.left),
              _buildTableCell('${item.quantity} ${item.unit}'),
              _buildTableCell('₹${item.rate?.toStringAsFixed(2) ?? '0.00'}'),
              _buildTableCell(
                '₹${item.returnAmount?.toStringAsFixed(2) ?? '0.00'}',
              ),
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
      child: googleInterText(
        text,
        fontSize: isHeader ? 12 : 11,
        fontWeight: isHeader ? FontWeight.bold : FontWeight.normal,
        textAlign: align,
      ),
    );
  }

  Widget _buildTotalsSection() {
    return Column(
      children: [
        _buildTotalRow('Total Return Amount', returnData.totalReturnAmount),
        _buildTotalRow('Adjusted Against Due', returnData.adjustedAgainstDue),
        const Divider(thickness: 1.5),
        _buildTotalRow(
          'Refund Amount',
          returnData.refundAmount,
          isBold: true,
          color: Colors.green,
        ),
      ],
    );
  }

  Widget _buildTotalRow(
    String label,
    double amount, {
    bool isBold = false,
    Color? color,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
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
            color: color,
          ),
        ],
      ),
    );
  }
}
