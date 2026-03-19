import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../api/controllers/customer_controllers_api.dart';
import '../../api/model/login_model_api.dart';
import '../../globals_variables.dart';
import '../../utils/fonts/google_fonts_utils.dart';
import '../../utils/theme/color/color_theme.dart';

class CustomerAccountScreen extends StatefulWidget {
  final LoginModelApi user;
  final String customerId;

  const CustomerAccountScreen({
    super.key,
    required this.customerId,
    required this.user,
  });

  static String routeName(String companyName, String customerId) =>
      "/$companyName/customers/$customerId";

  @override
  State<CustomerAccountScreen> createState() => _CustomerAccountScreenState();
}

class _CustomerAccountScreenState extends State<CustomerAccountScreen> {
  final CustomerControllersApi _customerControllerApi =
      CustomerControllersApi();

  Map<String, dynamic>? _customerAccount;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadCustomerAccount();
  }

  Future<void> _loadCustomerAccount() async {
    final account = await _customerControllerApi.getCustomerAccount(
      context: context,
      customerId: widget.customerId,
      webUri: webUri,
    );

    //debugPrint("Customer account response: $account");

    setState(() {
      _customerAccount = account;
      _loading = false;
    });
  }

  Widget _buildCustomerHeader(
    Map<String, dynamic> customer,
    num totalDue,
    num totalCredit,
  ) {
    final netBalance = totalCredit - totalDue;
    final isDue = netBalance < 0;

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          /// 🔹 TOP USER INFO
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Colors.blue.withAlpha(30),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    customer["name"]?[0] ?? "C",
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      customer["name"] ?? "",
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      customer["phone"] ?? "",
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  ],
                ),
              ),

              /// NET BALANCE
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    "₹${netBalance.abs().toStringAsFixed(2)}",
                    style: TextStyle(
                      color: isDue ? Colors.red : Colors.green,
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                    ),
                  ),
                  Text(
                    isDue ? "Due" : "Advance",
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 12),

          /// 🔹 SUMMARY ROW
          Row(
            children: [
              Expanded(child: _summaryCard("Total Due", totalDue, Colors.red)),
              const SizedBox(width: 8),
              Expanded(
                child: _summaryCard("Credit", totalCredit, Colors.green),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryCard(String title, num value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: color.withAlpha(30),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Text(title, style: TextStyle(fontSize: 12, color: color)),
          const SizedBox(height: 4),
          Text(
            "₹${value.toStringAsFixed(2)}",
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _salesTab() {
    final sales = _customerAccount!["sales"] ?? [];

    if (sales.isEmpty) {
      return const Center(child: Text("No sales found"));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: sales.length,
      itemBuilder: (context, index) {
        final sale = sales[index];

        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            title: Text("Invoice ${sale["invoiceNo"]}"),
            subtitle: Text("₹${sale["grandTotal"]}"),
            trailing: Text(
              sale["paymentStatus"] ?? "",
              style: TextStyle(
                color: sale["paymentStatus"] == "Paid"
                    ? Colors.green
                    : Colors.red,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _returnsTab() {
    final returns = _customerAccount!["returns"] ?? [];

    if (returns.isEmpty) {
      return const Center(child: Text("No returns"));
    }

    return ListView.builder(
      itemCount: returns.length,
      itemBuilder: (context, index) {
        final item = returns[index];

        return ListTile(
          title: Text(item["returnInvoiceNo"] ?? ""),
          subtitle: Text("₹${item["totalReturnAmount"]}"),
        );
      },
    );
  }

  Widget _creditTab() {
    final credits = _customerAccount!["credits"] ?? [];

    if (credits.isEmpty) {
      return const Center(child: Text("No store credit"));
    }

    return ListView.builder(
      itemCount: credits.length,
      itemBuilder: (context, index) {
        final credit = credits[index];

        return ListTile(
          title: Text("Credit ₹${credit["creditAmount"]}"),
          subtitle: Text("Remaining ₹${credit["remainingAmount"]}"),
        );
      },
    );
  }

  Widget _paymentsTab() {
    final payments = _customerAccount!["payments"] ?? [];

    if (payments.isEmpty) {
      return const Center(child: Text("No payments"));
    }

    return ListView.builder(
      itemCount: payments.length,
      itemBuilder: (context, index) {
        final payment = payments[index];

        return ListTile(
          title: Text("₹${payment["totalAmount"]}"),
          subtitle: Text(payment["paymentMethod"] ?? ""),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_customerAccount == null) {
      return const Scaffold(body: Center(child: Text("Customer not found")));
    }

    final customer = _customerAccount!["customer"] ?? {};
    final totalDue = _customerAccount!["totalDue"] ?? 0;
    final totalCredit = _customerAccount!["totalCredit"] ?? 0;

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: const Color.fromRGBO(
            2,
            70,
            166,
            1,
          ), // Your Warehouse Blue
          elevation: 6,
          centerTitle: true,
          // Ensure the back button and icons stay crisp white
          iconTheme: const IconThemeData(color: Colors.white),
          title: googleInterText(
            customer["name"] ?? "Customer",
            color: Colors.white, // Pure white for high contrast
            fontWeight: FontWeight.w700,
            fontSize: 24,
          ),
          bottom: TabBar(
            indicatorColor: Colors.white, // Keeps the selection line sharp
            indicatorWeight: 3.0,
            labelColor: Colors.white, // Selected Tab Text
            unselectedLabelColor: const Color.fromARGB(
              255,
              208,
              208,
              211,
            ), // Professional Neutral Grey
            labelStyle: GoogleFonts.inter(
              fontWeight: FontWeight.w700,
              fontSize: 18,
              letterSpacing: 0.1,
            ),
            unselectedLabelStyle: GoogleFonts.inter(
              fontWeight: FontWeight.w500,
              fontSize: 14,
              letterSpacing: 0.1,
            ),
            tabs: const [
              Tab(text: "Sales"),
              Tab(text: "Returns"),
              Tab(text: "Credit"),
              Tab(text: "Payments"),
            ],
          ),
        ),

        body: LayoutBuilder(
          builder: (context, constraints) {
            bool isWeb = constraints.maxWidth > 900;

            Widget content = Column(
              children: [
                _buildCustomerHeader(customer, totalDue, totalCredit),
                Divider(height: 1),
                Expanded(
                  child: TabBarView(
                    children: [
                      _salesTab(),
                      _returnsTab(),
                      _creditTab(),
                      _paymentsTab(),
                    ],
                  ),
                ),
              ],
            );

            return isWeb
                ? Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1200),
                      child: content,
                    ),
                  )
                : content;
          },
        ),
      ),
    );
  }
}
