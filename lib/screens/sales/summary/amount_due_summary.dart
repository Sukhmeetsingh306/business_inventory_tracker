import 'package:flutter/material.dart';

import '../../../api/model/login_model_api.dart';

class AmountDueSummary extends StatefulWidget {
  final LoginModelApi user;
  const AmountDueSummary({super.key, required this.user});

  static String routeName(String companyName) =>
      "/sales-Detail/$companyName/amount-due-summary";

  @override
  State<AmountDueSummary> createState() => _AmountDueSummaryState();
}

class _AmountDueSummaryState extends State<AmountDueSummary> {
  @override
  Widget build(BuildContext context) {
    return Center(child: Text('Amount Due Summary'));
  }
}
