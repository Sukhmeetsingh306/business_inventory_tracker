import 'package:flutter/material.dart';

import '../api/model/login_model_api.dart';
import '../utils/fonts/google_fonts_utils.dart';
import '../utils/theme/color/color_theme.dart';

class DashboardScreen extends StatefulWidget {
  final LoginModelApi? user;

  const DashboardScreen({super.key, required this.user});

  static const String routeName = '/dashboard';
  static String routePath = '/dashboard';

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final int availableItems = 320;
  final int outOfStock = 25;
  late int totalProducts = availableItems + outOfStock;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: AppBar(
        backgroundColor: ColorTheme.color.warehouseBackgroundColor,
        title: googleInterText(
          "Dashboard",
          color: ColorTheme.color.textWhiteColor,
          fontWeight: FontWeight.w700,
          fontSize: 24,
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 6,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            tooltip: 'Logout',
            onPressed: () {
              // Implement logout functionality here
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            googleInterText(
              widget.user?.companyName ?? 'Unknown Company',
              fontWeight: FontWeight.w700,
              fontSize: 25,
              color: Colors.black87,
            ),

            const SizedBox(height: 20),
            TotalValueCard(totalValue: '₹62,000'),
            const SizedBox(height: 30),

            Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      DataStatCard(
                        title: 'Total Products',
                        value: totalProducts.toString(),
                        icon: Icons.inventory_2_outlined,
                        valueColor: Colors.blue,
                      ),
                      DataStatCard(
                        title: 'Available Items',
                        value: availableItems.toString(),
                        icon: Icons.check_circle_outline,
                        valueColor: Colors.green,
                      ),
                      DataStatCard(
                        title: 'Out of Stock',
                        value: outOfStock.toString(),
                        icon: Icons.error_outline,
                        valueColor: Colors.redAccent,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class TotalValueCard extends StatelessWidget {
  final String totalValue;

  const TotalValueCard({super.key, required this.totalValue});

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 10,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            colors: [
              ColorTheme.color.warehouseBackgroundColor.withAlpha(700),
              ColorTheme.color.warehouseBackgroundColor.withAlpha(500),
              ColorTheme.color.warehouseBackgroundColor.withAlpha(200),
              ColorTheme.color.warehouseBackgroundColor,
              Color(0xFF2575FC),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: const [
            BoxShadow(
              color: Colors.black26,
              offset: Offset(0, 8),
              blurRadius: 12,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            googleTextSands(
              'Total Value',
              color: Colors.white70,
              fontSize: 22,
              fontWeight: FontWeight.w600,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                googleInterText(
                  '₹',
                  color: Colors.white,
                  fontSize: 34,
                  fontWeight: FontWeight.w900,
                ),
                const SizedBox(width: 6),
                googleInterText(
                  totalValue.replaceAll('₹', ''),
                  color: Colors.white,
                  fontSize: 34,
                  fontWeight: FontWeight.w900,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class DataStatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color? valueColor;

  const DataStatCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final Color color = valueColor ?? Colors.grey.shade800;
    return Card(
      elevation: 5,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          // TODO: Add tap behavior for details or navigation
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 20),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 28, color: color),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  googleTextSands(
                    title,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                  const SizedBox(height: 4),
                  googleInterText(
                    value,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
