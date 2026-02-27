import 'package:business_inventory_app/api/model/login_model_api.dart';
import 'package:flutter/material.dart';

class TotalRevenueSummary extends StatefulWidget {
  final LoginModelApi user;
  const TotalRevenueSummary({super.key, required this.user});

  static String routeName(String companyName) =>
      "/sales-Detail/$companyName/total-revenue-summary";

  @override
  State<TotalRevenueSummary> createState() => _TotalRevenueSummaryState();
}

class _TotalRevenueSummaryState extends State<TotalRevenueSummary> {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        "Total Revenue Summary",
        style: Theme.of(context).textTheme.headlineMedium,
      ),
    );
  }
}
