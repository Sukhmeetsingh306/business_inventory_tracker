import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../utils/fonts/google_fonts_utils.dart';
import '../../../../utils/theme/color/color_theme.dart';

import 'settlement_invoice_pdf.dart';

class SettlementInvoicePreviewScreen extends StatelessWidget {
  final Map<String, dynamic> settlement;
  final Map<String, dynamic> user;

  static String routeName(String companyName, String customerId) =>
      "/$companyName/customers/$customerId/settlement-receipt";

  const SettlementInvoicePreviewScreen({
    super.key,
    required this.settlement,
    required this.user,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: ColorTheme.color.warehouseBackgroundColor,
        title: googleInterText(
          "Settlement Receipt",
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: 20,
        ),
        iconTheme: const IconThemeData(color: Colors.transparent),
        elevation: 0,
      ),
      body: Column(
        children: [
          // Receipt Display Area
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: _buildReceiptContent(context),
              ),
            ),
          ),

          // Action Buttons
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
                        await SettlementPdfGenerator.generateAndPrint(
                          settlement: settlement,
                          user: user,
                        );
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Error printing receipt: $e'),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      }
                    },
                    icon: const Icon(Icons.print),
                    label: const Text('Print Receipt'),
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
                    onPressed: () => context.pop(true),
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

  Widget _buildReceiptContent(BuildContext context) {
    final customer = settlement["customer"] ?? {};
    final companyName = user["companyName"] ?? "Company Name";
    final initial = companyName.toString().trim().isNotEmpty
        ? companyName.substring(0, 1).toUpperCase()
        : "C";

    final type = settlement["type"];

    final isReceive = type == "Receive Payment";
    final isRefund = type == "Pay Customer";
    final isAddDue = type == "Add Due";
    final isAddCredit = type == "Add Credit";
    final amount = (settlement["amount"] ?? 0).toDouble();

    final remainingDue = (settlement["remainingDue"] ?? 0).toDouble();
    final remainingCredit = (settlement["remainingCredit"] ?? 0).toDouble();

    double previousDue = remainingDue;
    double previousCredit = remainingCredit;

    if (isReceive) {
      previousDue = remainingDue + amount;
    } else if (isRefund) {
      previousCredit = remainingCredit + amount;
    } else if (isAddDue) {
      previousDue = remainingDue - amount;
    } else if (isAddCredit) {
      previousCredit = remainingCredit - amount;
    }

    String formattedDate = 'N/A';
    if (settlement["date"] != null &&
        settlement["date"].toString().isNotEmpty) {
      try {
        DateTime d = settlement["date"] is DateTime
            ? settlement["date"]
            : DateTime.parse(settlement["date"].toString());

        formattedDate =
            '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';
      } catch (e) {
        formattedDate = settlement["date"]
            .toString(); // Fallback if parsing fails
      }
    }

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with Company Logo/Name
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Company Logo Block
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: ColorTheme.color.warehouseBackgroundColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: googleInterText(
                  initial,
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),

              // Receipt Title & Status
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  googleInterText(
                    'PAYMENT RECEIPT',
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                  googleInterText(
                    'Customer Copy',
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                  const SizedBox(height: 4),
                  googleInterText(
                    settlement["type"]?.toString() ?? "Settlement",
                    fontSize: 12,
                    color: ColorTheme.color.greenColor,
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Business Name standalone heading
          googleInterText(
            companyName,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),

          const Divider(height: 30, thickness: 1.5),

          // Transaction Details Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildInfoRow('Date', formattedDate),
                    _buildInfoRow(
                      'Transaction Type',
                      settlement["type"]?.toString() ?? 'N/A',
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildInfoRow(
                      'Payment Method',
                      settlement["paymentMethod"]?.toString() ?? 'N/A',
                    ),
                    _buildInfoRow(
                      'Reference',
                      settlement["reference"]?.toString() ?? 'N/A',
                    ), // Add if applicable
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Responsive Billing Info
          LayoutBuilder(
            builder: (context, constraints) {
              final isSmallScreen = constraints.maxWidth < 600;

              final billFromContent = _buildSection(
                title: 'Received By',
                content: [
                  companyName,
                  if (user["phone"] != null) 'Ph: ${user["phone"]}',
                  if (user["email"] != null) 'Email: ${user["email"]}',
                ],
              );

              final billToContent = _buildSection(
                title: 'Received From',
                content: [
                  customer["name"]?.toString() ?? "N/A",
                  if (customer["phone"] != null) 'Ph: ${customer["phone"]}',
                  if (customer["email"] != null &&
                      customer["email"].toString().trim().isNotEmpty)
                    'Email: ${customer["email"]}',
                ],
              );

              if (isSmallScreen) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    billFromContent,
                    const SizedBox(height: 16),
                    billToContent,
                  ],
                );
              }

              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 1, child: billFromContent),
                  const SizedBox(width: 16),
                  Expanded(flex: 1, child: billToContent),
                ],
              );
            },
          ),

          const SizedBox(height: 30),

          // Financial Summary
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Column(
              children: [
                /// 🔥 PREVIOUS BALANCE
                _buildAmountRow(
                  'Previous Due',
                  previousDue,
                  color: Colors.red.shade400,
                ),

                _buildAmountRow(
                  'Previous Credit',
                  previousCredit,
                  color: Colors.green.shade400,
                ),

                const Divider(thickness: 1.5),

                /// 🔥 SETTLED
                _buildAmountRow(
                  isReceive ? 'Settled Against Due' : 'Settled Against Credit',
                  amount,
                ),

                const Divider(thickness: 1.5),

                /// 🔥 AFTER
                _buildAmountRow(
                  'Remaining Due',
                  remainingDue,
                  color: Colors.red.shade700,
                ),

                _buildAmountRow(
                  'Remaining Credit',
                  remainingCredit,
                  color: Colors.green.shade700,
                ),

                const Divider(thickness: 1.5),

                /// 🔥 NET BALANCE (FIXED)
                _buildAmountRow(
                  'Net Balance',
                  remainingDue - remainingCredit,
                  isBold: true,
                ),
              ],
            ),
          ),

          const SizedBox(height: 40),

          // Signature
          Align(
            alignment: Alignment.centerRight,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                googleInterText(
                  'for $companyName',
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

          const SizedBox(height: 40),

          // Inventory Manager Footer
          const Divider(thickness: 1, color: Colors.black12),
          const SizedBox(height: 12),
          Center(
            child: googleInterText(
              'billed from Inventory Manager',
              fontSize: 12,
              color: Colors.grey.shade500,
              fontWeight: FontWeight.w500,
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

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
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
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildAmountRow(
    String label,
    dynamic value, {
    bool isBold = false,
    Color? color,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          googleInterText(
            label,
            fontSize: isBold ? 16 : 14,
            fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
          ),
          googleInterText(
            "₹${(value ?? 0).toString()}",
            fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
            fontSize: isBold ? 16 : 14,
            color: color ?? Colors.black,
          ),
        ],
      ),
    );
  }
}
