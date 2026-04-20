import 'package:flutter/material.dart';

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
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: const [
                    BoxShadow(color: Colors.black12, blurRadius: 6),
                  ],
                ),
                child: _buildContent(),
              ),
            ),
          ),

          /// ACTIONS
          Container(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      await SettlementPdfGenerator.generateAndPrint(
                        settlement: settlement,
                        user: user,
                      );
                    },
                    icon: const Icon(Icons.print),
                    label: const Text("Print"),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.check),
                    label: const Text("Done"),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    final customer = settlement["customer"];

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          /// HEADER
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              googleInterText(
                user["companyName"] ?? "",
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  googleInterText(
                    "PAYMENT RECEIPT",
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                  googleInterText(
                    settlement["type"],
                    color: Colors.green,
                    fontSize: 12,
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 20),

          /// CUSTOMER
          _section("Bill To", [
            customer["name"],
            "Ph: ${customer["phone"]}",
            if (customer["email"] != null &&
                customer["email"].toString().trim().isNotEmpty)
              "Email: ${customer["email"]}",
          ]),

          const Divider(height: 30),

          /// DETAILS
          _infoRow("Date", settlement["date"]),
          _infoRow("Payment Method", settlement["paymentMethod"]),
          _infoRow("Transaction Type", settlement["type"]),

          const SizedBox(height: 20),

          /// AMOUNT BOX
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              children: [
                _amountRow("Amount", settlement["amount"]),
                const SizedBox(height: 6),
                _amountRow("Remaining Balance", settlement["remaining"]),
              ],
            ),
          ),

          const SizedBox(height: 30),

          Align(
            alignment: Alignment.centerRight,
            child: Column(
              children: [
                googleInterText("Authorized Signatory"),
                const SizedBox(height: 40),
                googleInterText(user["companyName"]),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _section(String title, List<dynamic> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        googleInterText(title, fontWeight: FontWeight.bold),
        const SizedBox(height: 6),
        ...items.map((e) => googleInterText(e.toString())),
      ],
    );
  }

  Widget _infoRow(String label, dynamic value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          googleInterText(label),
          googleInterText(value.toString(), fontWeight: FontWeight.w600),
        ],
      ),
    );
  }

  Widget _amountRow(String label, dynamic value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        googleInterText(label),
        googleInterText("₹${value.toString()}", fontWeight: FontWeight.bold),
      ],
    );
  }
}
