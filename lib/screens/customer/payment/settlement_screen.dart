import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../utils/fonts/google_fonts_utils.dart';
import '../../../utils/form/appTextButton_form.dart';
import 'package:go_router/go_router.dart';
import '../../../utils/routes/navigation_routes.dart';
import '../../../utils/theme/color/color_theme.dart';
import 'invoice/settlement_invoice_preview_screen.dart';

class SettlementScreen extends StatefulWidget {
  final Map<String, dynamic> customer;
  final double totalDue;
  final double totalCredit;
  final String webUri;

  const SettlementScreen({
    super.key,
    required this.customer,
    required this.totalDue,
    required this.totalCredit,
    required this.webUri,
  });

  static String routeName(String companyName, String customerId) =>
      "/$companyName/customers/$customerId/settlement-and-payment";

  @override
  State<SettlementScreen> createState() => _SettlementScreenState();
}

class _SettlementScreenState extends State<SettlementScreen> {
  final TextEditingController _mailController = TextEditingController();

  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _discountController = TextEditingController();

  String _selectedType = "Receive Payment";
  String _paymentMethod = "Cash";

  double remaining = 0;
  bool _isSubmitting = false;

  @override
  @override
  void initState() {
    super.initState();

    final options = _getSettlementOptions();
    _selectedType = options.first;

    _calculateRemaining();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _discountController.dispose();
    super.dispose();
  }

  List<String> _getSettlementOptions() {
    final due = widget.totalDue;
    final credit = widget.totalCredit;

    // Case 1: Only due exists
    if (due > 0 && credit == 0) {
      return ["Receive Payment", "Add Due"];
    }

    // Case 2: Only credit exists
    if (credit > 0 && due == 0) {
      return ["Pay Customer", "Add Credit"];
    }

    // Case 3: Both zero OR both exist → show all
    return ["Receive Payment", "Pay Customer", "Add Due", "Add Credit"];
  }

  void _calculateRemaining() {
    final amount = double.tryParse(_amountController.text) ?? 0;

    if (_selectedType == "Receive Payment") {
      remaining = widget.totalDue - amount;
    } else if (_selectedType == "Pay Customer") {
      remaining = widget.totalCredit - amount;
    } else if (_selectedType == "Add Due") {
      remaining = widget.totalDue + amount;
    } else if (_selectedType == "Add Credit") {
      remaining = widget.totalCredit + amount;
    }

    if (remaining < 0) remaining = 0;

    setState(() {});
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _resetForm() {
    _amountController.clear();
    _discountController.clear();

    setState(() {
      _paymentMethod = "Cash";
      remaining = 0;

      // optional: reset type based on logic
      _selectedType = widget.totalDue > 0 ? "Receive Payment" : "Pay Customer";
    });
  }

  Future<void> _submit() async {
    final amount = double.tryParse(_amountController.text) ?? 0;
    double updatedDue = widget.totalDue;
    double updatedCredit = widget.totalCredit;

    if (_selectedType == "Receive Payment") {
      updatedDue -= amount;
    } else if (_selectedType == "Pay Customer") {
      updatedCredit -= amount;
    } else if (_selectedType == "Add Due") {
      updatedDue += amount;
    } else if (_selectedType == "Add Credit") {
      updatedCredit += amount;
    }

    if (updatedDue < 0) updatedDue = 0;
    if (updatedCredit < 0) updatedCredit = 0;

    if (remaining < 0) {
      _showError("Remaining amount cannot be negative");
      return;
    }
    if (amount <= 0) {
      _showError("Enter valid amount");
      return;
    }

    if (_selectedType == "Receive Payment" &&
        (double.tryParse(_amountController.text) ?? 0) -
                (double.tryParse(_discountController.text) ?? 0) >
            widget.totalDue) {
      _showError("Remaining amount cannot be Greater than Total Due");
      return;
    }

    if (_selectedType == "Pay Customer" &&
        (double.tryParse(_amountController.text) ?? 0) > widget.totalCredit) {
      _showError("Remaining amount cannot be Greater than Total Credit");
      return;
    }
    setState(() {
      _isSubmitting = true;
    });

    try {
      final SharedPreferences pref = await SharedPreferences.getInstance();
      final token = pref.getString('auth_token');

      FocusScope.of(context).unfocus();

      final customerId = widget.customer["_id"] is Map
          ? widget.customer["_id"]["\$oid"]
          : widget.customer["_id"];

      final url = _selectedType == "Receive Payment"
          ? "${widget.webUri}/customers/$customerId/payments"
          : _selectedType == "Pay Customer"
          ? "${widget.webUri}/customers/$customerId/pay-credit"
          : _selectedType == "Add Due"
          ? "${widget.webUri}/customers/$customerId/add-due"
          : "${widget.webUri}/customers/$customerId/add-credit";

      final response = await http.post(
        Uri.parse(url),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token",
        },
        body: jsonEncode({
          "customerId": customerId,
          "amount": amount,
          "paymentMethod": _paymentMethod,
        }),
      );

      debugPrint("STATUS: ${response.statusCode}");
      debugPrint("RESPONSE: ${response.body}");

      Map<String, dynamic> data = {};

      try {
        data = jsonDecode(response.body);
      } catch (e) {
        _showError("Invalid server response");
        debugPrint("RAW RESPONSE: ${response.body}");
        return;
      }
      if (data["success"]) {
        final settlementData = {
          "customer": widget.customer,
          "amount": amount,
          "paymentMethod": _paymentMethod,
          "type": _selectedType,
          "date": DateTime.now().toString(),

          "remainingDue": updatedDue,
          "remainingCredit": updatedCredit,
        };

        final result = await context.push(
          SettlementInvoicePreviewScreen.routeName(
            widget.customer["_id"],
            widget.customer["_id"],
          ),
          extra: {
            "settlement": settlementData,
            "user": {"companyName": "Your Business"},
          },
        );

        if (result == true && mounted) {
          _resetForm();
          context.pop(true);
        }
      } else {
        _showError("Something went wrong");
      }
    } catch (e) {
      _showError(e.toString());
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  InputDecoration _inputDecoration({
    required String hintText,
    Widget? prefixIcon,
  }) {
    return InputDecoration(
      hintText: hintText,
      prefixIcon: prefixIcon,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: ColorTheme.color.warehouseBackgroundColor,
          width: 1.4,
        ),
      ),
    );
  }

  Widget _label(String text) {
    return Align(
      alignment: Alignment.centerLeft,
      child: googleInterText(
        text,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: Colors.black87,
      ),
    );
  }

  Widget _buildSummaryCard({
    required String title,
    required String amount,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: color.withOpacity(0.15),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                googleInterText(
                  title,
                  fontSize: 13,
                  color: Colors.grey.shade700,
                  fontWeight: FontWeight.w500,
                ),
                const SizedBox(height: 4),
                googleInterText(
                  amount,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _mailSettlement() {
    final options = _getSettlementOptions();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label("Settlement Type"),
        const SizedBox(height: 6),

        DropdownButtonFormField<String>(
          value: options.contains(_selectedType)
              ? _selectedType
              : options.first,
          decoration: _inputDecoration(
            hintText: "Settlement Type",
            prefixIcon: const Icon(Icons.swap_horiz),
          ),
          items: options.map((type) {
            return DropdownMenuItem(value: type, child: Text(type));
          }).toList(),
          onChanged: (value) {
            setState(() {
              _selectedType = value!;
              _calculateRemaining();
            });
          },
        ),
        const SizedBox(height: 15),

        _label("Payment Method"),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          value: _paymentMethod,
          decoration: _inputDecoration(
            hintText: "Payment Method",
            prefixIcon: const Icon(Icons.account_balance_wallet_outlined),
          ),
          items: [
            "Cash",
            "UPI",
            "Card",
            "Bank",
          ].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
          onChanged: (value) {
            setState(() {
              _paymentMethod = value!;
            });
          },
        ),
      ],
    );
  }

  Widget _leftPart() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label("Customer Name"),
        const SizedBox(height: 6),
        TextFormField(
          initialValue: widget.customer["name"] ?? "",
          readOnly: true,
          decoration: _inputDecoration(
            hintText: "Customer Name",
            prefixIcon: const Icon(Icons.person_outline),
          ),
        ),
        const SizedBox(height: 15),

        _label("Phone Number"),
        const SizedBox(height: 6),
        TextFormField(
          initialValue: widget.customer["phone"] ?? "",
          readOnly: true,
          decoration: _inputDecoration(
            hintText: "Phone Number",
            prefixIcon: const Icon(Icons.phone_outlined),
          ),
        ),
        const SizedBox(height: 15),
        if (widget.customer["email"] != null &&
            widget.customer["email"].toString().trim().isNotEmpty) ...[
          _label("Customer Email"),
          const SizedBox(height: 6),
          TextFormField(
            initialValue: widget.customer["email"],
            readOnly: true,
            decoration: _inputDecoration(
              hintText: "Customer Email",
              prefixIcon: const Icon(Icons.email_outlined),
            ),
          ),
          const SizedBox(height: 16),
        ],
        if (widget.customer['addressComponents'] != null &&
            widget.customer['addressComponents']
                .toString()
                .trim()
                .isNotEmpty) ...[
          _label("Customer Address"),
          const SizedBox(height: 6),
          TextFormField(
            initialValue: buildAddress(widget.customer) ?? "",
            readOnly: true,
            maxLines: 3,
            decoration: _inputDecoration(
              hintText: "Customer Address",
              prefixIcon: const Icon(Icons.location_on_outlined),
            ),
          ),
          const SizedBox(height: 16),
        ],
        if (widget.customer['gstNumber'] != null &&
            widget.customer['gstNumber'].toString().trim().isNotEmpty) ...[
          _label("Customer GSTIN"),
          const SizedBox(height: 6),
          TextFormField(
            initialValue: widget.customer["gstNumber"],
            readOnly: true,
            decoration: _inputDecoration(
              hintText: "Customer GSTIN",
              prefixIcon: const Icon(Icons.confirmation_num_outlined),
            ),
          ),
          const SizedBox(height: 16),
        ],
        const SizedBox(height: 15),

        if ((widget.customer["email"] == null ||
                widget.customer["email"].toString().trim().isEmpty) &&
            (widget.customer["gstNumber"] == null ||
                widget.customer["gstNumber"].toString().trim().isEmpty))
          _mailSettlement(),
      ],
    );
  }

  Widget _rightPart() {
    final bool isReceive = _selectedType == "Receive Payment";

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if ((widget.customer["email"] != null &&
                widget.customer["email"].toString().trim().isNotEmpty) ||
            (widget.customer["gstNumber"] != null &&
                widget.customer["gstNumber"].toString().trim().isNotEmpty))
          _mailSettlement(),
        _label("Account Summary"),
        const SizedBox(height: 8),

        if (widget.totalDue > 0)
          _buildSummaryCard(
            title: "Total Due",
            amount: "₹${widget.totalDue.toStringAsFixed(2)}",
            color: Colors.red,
            icon: Icons.warning_amber_rounded,
          ),

        if (widget.totalDue > 0 && widget.totalCredit > 0)
          const SizedBox(height: 10),

        if (widget.totalCredit > 0)
          _buildSummaryCard(
            title: "Total Credit",
            amount: "₹${widget.totalCredit.toStringAsFixed(2)}",
            color: Colors.green,
            icon: Icons.account_balance_wallet,
          ),

        const SizedBox(height: 18),

        _label("Amount"),
        const SizedBox(height: 6),
        TextField(
          controller: _amountController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: _inputDecoration(
            hintText: "Enter Amount",
            prefixIcon: const Icon(Icons.currency_rupee_outlined),
          ),
          onChanged: (_) => _calculateRemaining(),
        ),

        // if (isReceive) ...[
        //   const SizedBox(height: 15),
        //   _label("Discount"),
        //   const SizedBox(height: 6),
        //   TextField(
        //     controller: _discountController,
        //     keyboardType: const TextInputType.numberWithOptions(decimal: true),
        //     decoration: _inputDecoration(
        //       hintText: "Enter Discount",
        //       prefixIcon: const Icon(Icons.discount_outlined),
        //     ),
        //     onChanged: (_) => _calculateRemaining(),
        //   ),
        // ],
        const SizedBox(height: 20),

        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: remaining > 0
                ? Colors.orange.withOpacity(0.08)
                : Colors.green.withOpacity(0.08),
            border: Border.all(
              color: remaining > 0
                  ? Colors.orange.withOpacity(0.30)
                  : Colors.green.withOpacity(0.30),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              googleInterText(
                "Remaining Amount",
                fontSize: 13,
                color: Colors.grey.shade700,
              ),
              const SizedBox(height: 6),
              googleInterText(
                "₹${remaining.toStringAsFixed(2)}",
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: remaining == 0
                    ? Colors.green
                    : remaining < widget.totalDue
                    ? Colors.orange.shade800
                    : Colors.red,
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        Row(
          children: [
            Expanded(
              child: AppTextButton(
                buttonText: "Cancel",
                gradientColors: ColorTheme.color.cancelButtonColor,
                onPressed: () => pop(context),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: AppTextButton(
                buttonText: _isSubmitting
                    ? "Processing..."
                    : _selectedType == "Receive Pay"
                    ? "Receive Payment"
                    : _selectedType == "Pay Customer"
                    ? "Pay Customer"
                    : _selectedType == "Add Due"
                    ? "Add Due"
                    : "Add Credit",
                onPressed: _isSubmitting ? null : _submit,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMobile() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [_leftPart(), const SizedBox(height: 20), _rightPart()],
    );
  }

  Widget _buildWeb() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 5, child: _leftPart()),
        Container(
          width: 2,
          margin: const EdgeInsets.symmetric(horizontal: 16),
          color: Colors.transparent,
        ),
        Expanded(flex: 5, child: _rightPart()),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isLargeScreen = constraints.maxWidth > 900;

        return Scaffold(
          backgroundColor: const Color(0xFFF3F4F6),
          appBar: AppBar(
            backgroundColor: ColorTheme.color.warehouseBackgroundColor,
            title: googleInterText(
              "Settlement",
              color: ColorTheme.color.textWhiteColor,
              fontWeight: FontWeight.w700,
              fontSize: 24,
            ),
            iconTheme: const IconThemeData(color: Colors.white),
            elevation: 6,
            centerTitle: true,
          ),
          body: GestureDetector(
            onTap: () {
              FocusScope.of(context).unfocus();
            },
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: LinearGradient(
                      colors: [
                        ColorTheme.color.warehouseBackgroundColor.withAlpha(
                          700,
                        ),
                        ColorTheme.color.warehouseBackgroundColor.withAlpha(
                          200,
                        ),
                        ColorTheme.color.warehouseBackgroundColor,
                        const Color(0xFF2575FC),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black26,
                        blurRadius: 10,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 20),
                      Center(
                        child: googleInterText(
                          widget.customer["name"] ?? "Customer",
                          fontSize: 24,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8.0),
                          child: googleInterText(
                            'Settlement & Payment Details',
                            fontSize: 14,
                            color: Colors.white70,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Card(
                          color: const Color.fromARGB(231, 255, 255, 255),
                          elevation: 5,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: isLargeScreen ? _buildWeb() : _buildMobile(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

String? buildAddress(Map<String, dynamic> customer) {
  // If formatted address exists → use it
  if (customer["address"] != null &&
      customer["address"].toString().trim().isNotEmpty) {
    return customer["address"];
  }

  final comp = customer["addressComponents"];

  if (comp == null) return null;

  final parts = [
    comp["street"],
    comp["city"],
    comp["state"],
    comp["postalCode"],
    comp["country"],
  ];

  // Remove null/empty values
  final filtered = parts
      .where((e) => e != null && e.toString().trim().isNotEmpty)
      .toList();

  if (filtered.isEmpty) return null;

  return filtered.join(", ");
}
