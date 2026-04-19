import 'package:business_inventory_app/globals_variables.dart';
import 'package:business_inventory_app/screens/customer/payment/settlement_screen.dart';
import 'package:flutter/material.dart';

import '../../../api/controllers/customer_controllers_api.dart';

class SettlementLoaderScreen extends StatefulWidget {
  final String customerId;

  const SettlementLoaderScreen({super.key, required this.customerId});

  @override
  State<SettlementLoaderScreen> createState() => _SettlementLoaderScreenState();
}

class _SettlementLoaderScreenState extends State<SettlementLoaderScreen> {
  Map<String, dynamic>? data;
  bool isLoading = true;

  final CustomerControllersApi _customerControllerApi =
      CustomerControllersApi();

  @override
  void initState() {
    super.initState();
    _loadCustomer();
  }

  Future<void> _loadCustomer() async {
    try {
      final result = await _customerControllerApi.getCustomerById(
        webUri: webUri,
        context: context,
        customerId: widget.customerId,
      );

      setState(() {
        data = result;
        isLoading = false;
      });
    } catch (e) {
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (data == null) {
      return const Scaffold(
        body: Center(child: Text("Failed to load customer")),
      );
    }

    return SettlementScreen(
      customer: data!["customer"],
      totalDue: (data!["totalDue"] ?? 0).toDouble(),
      totalCredit: (data!["totalCredit"] ?? 0).toDouble(),
      webUri: "", // pass properly if needed
    );
  }
}
