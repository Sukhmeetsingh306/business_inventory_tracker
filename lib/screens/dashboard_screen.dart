import 'package:flutter/material.dart';

import '../utils/fonts/google_fonts_utils.dart';
import '../utils/theme/color/color_theme.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  static const String routeName = '/dashboard';
  static const String routePath = '/dashboard';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: AppBar(
        backgroundColor: ColorTheme.color.warehouseBackgroundColor,
        title: googleInterText(
          "DashBoard",
          color: ColorTheme.color.textWhiteColor,
          fontWeight: FontWeight.w600,
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 4,
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(Icons.logout, color: Colors.white),
            onPressed: () {},
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            googleInterText('Stats'),
            const SizedBox(height: 10),
            _buildStatCard(
              title: 'Total Value',
              value: '62000',
              icon: '₹',
              color: Colors.green,
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildDataStatCard(
                    title: 'Total Products',
                    value: '1500',
                    color: Colors.blue,
                  ),
                  const SizedBox(width: 10),
                  _buildDataStatCard(title: 'Items', value: '320'),
                  const SizedBox(width: 10),
                  _buildDataStatCard(
                    title: 'Out Of Stock',
                    value: '25',
                    color: Colors.redAccent,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    String? icon,
    Color? color,
  }) {
    return Card(
      elevation: 5,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(8)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            googleTextSands(
              title,
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: color,
            ),
            Row(
              children: [
                googleInterText(
                  icon ?? '',
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                ),
                SizedBox(width: 4),
                googleInterText(
                  value,
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDataStatCard({
    required String title,
    required String value,
    String? icon,
    Color? color,
  }) {
    return Card(
      elevation: 5,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(8)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            googleTextSands(
              title,
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: color,
            ),
            Row(
              children: [
                googleInterText(
                  icon ?? '',
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
                SizedBox(width: 4),
                googleInterText(
                  value,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
