import 'package:flutter/material.dart';

import '../../api/controllers/customer_controllers_api.dart';
import '../../api/model/login_model_api.dart';
import '../../globals_variables.dart';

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
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                child: Text(customer["name"]?[0] ?? "?"),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    customer["name"] ?? "",
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(customer["phone"] ?? ""),
                ],
              ),
            ],
          ),

          const SizedBox(height: 16),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _summaryCard("Total Due", totalDue, Colors.red),
              _summaryCard("Store Credit", totalCredit, Colors.green),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryCard(String title, num value, Color color) {
    return Column(
      children: [
        Text(title),
        const SizedBox(height: 4),
        Text(
          "₹${value.toStringAsFixed(2)}",
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ],
    );
  }

  Widget _salesTab() {
    final sales = _customerAccount!["sales"] ?? [];

    if (sales.isEmpty) {
      return const Center(child: Text("No sales found"));
    }

    return ListView.builder(
      itemCount: sales.length,
      itemBuilder: (context, index) {
        final sale = sales[index];

        return ListTile(
          title: Text("Invoice ${sale["invoiceNo"]}"),
          subtitle: Text("₹${sale["grandTotal"]}"),
          trailing: Text(sale["paymentStatus"] ?? ""),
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
          title: Text(customer["name"] ?? "Customer"),
          bottom: const TabBar(
            tabs: [
              Tab(text: "Sales"),
              Tab(text: "Returns"),
              Tab(text: "Store Credit"),
              Tab(text: "Payments"),
            ],
          ),
        ),
        body: Column(
          children: [
            _buildCustomerHeader(customer, totalDue, totalCredit),

            const Divider(),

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
        ),
      ),
    );
  }
}
