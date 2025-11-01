// screens/sales/sales_dashboard_screen.dart
import 'package:business_inventory_app/globals_variables.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../api/controllers/sales_controller_api.dart';
import '../../api/model/login_model_api.dart';
import '../../api/model/sales_model_api.dart';
import '../../utils/fonts/google_fonts_utils.dart';
import '../../utils/theme/color/color_theme.dart';

class SalesDashboardScreen extends StatefulWidget {
  final LoginModelApi user;

  const SalesDashboardScreen({super.key, required this.user});

  static String routeName(String companyName) => '/salesDetail/$companyName';
  static String routePath(String companyName) => '/salesDetail/:company';

  @override
  State<SalesDashboardScreen> createState() => _SalesDashboardScreenState();
}

class _SalesDashboardScreenState extends State<SalesDashboardScreen> {
  final SalesControllersApi _salesController = SalesControllersApi();
  Map<String, dynamic>? _summary;
  List<SaleModelApi> _recentSales = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    setState(() => _isLoading = true);

    try {
      // Fetch summary
      final summary = await _salesController.fetchSalesSummary(
        context: context,
        webUri: webUri,
      );

      // Fetch recent sales
      final recentSales = await _salesController.fetchSales(
        context: context,
        webUri: webUri,
        limit: 5,
      );

      setState(() {
        _summary = summary;
        _recentSales = recentSales;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading dashboard: $e');
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: AppBar(
        backgroundColor: ColorTheme.color.warehouseBackgroundColor,
        title: googleInterText(
          "Sales Dashboard",
          color: ColorTheme.color.textWhiteColor,
          fontWeight: FontWeight.w700,
          fontSize: 24,
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 6,
        centerTitle: true,
        actions: [
          IconButton(icon: Icon(Icons.refresh), onPressed: _loadDashboardData),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadDashboardData,
              child: SingleChildScrollView(
                physics: AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Summary Cards
                    if (_summary != null) ...[
                      _buildSummarySection(),
                      SizedBox(height: 20),
                    ],

                    // Quick Actions
                    _buildQuickActions(),
                    SizedBox(height: 20),

                    // Recent Sales
                    _buildRecentSalesSection(),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildSummarySection() {
    final summaryData = _summary?['summary'] ?? {};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        googleInterText(
          'Sales Summary',
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
        SizedBox(height: 12),
        GridView.count(
          shrinkWrap: true,
          physics: NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.5,
          children: [
            _buildStatCard(
              'Total Sales',
              '${summaryData['totalSales'] ?? 0}',
              Icons.receipt_long,
              Colors.blue,
            ),
            _buildStatCard(
              'Total Revenue',
              '₹${(summaryData['totalRevenue'] ?? 0).toStringAsFixed(2)}',
              Icons.currency_rupee,
              Colors.green,
            ),
            _buildStatCard(
              'Amount Due',
              '₹${(summaryData['totalDue'] ?? 0).toStringAsFixed(2)}',
              Icons.pending_actions,
              Colors.orange,
            ),
            _buildStatCard(
              'Items Sold',
              '${(summaryData['totalQuantitySold'] ?? 0).toStringAsFixed(0)}',
              Icons.inventory_2,
              Colors.purple,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, color: color, size: 28),
                Container(
                  padding: EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                googleInterText(
                  title,
                  fontSize: 12,
                  color: Colors.grey.shade600,
                ),
                SizedBox(height: 4),
                googleInterText(
                  value,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        googleInterText(
          'Quick Actions',
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
        SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildActionButton(
                'New Sale',
                Icons.add_circle_outline,
                Colors.green,
                () {
                  context.push(
                    '/${widget.user.companyName}/sales/add-sale',
                    extra: {'user': widget.user},
                  );
                },
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: _buildActionButton(
                'View All',
                Icons.list_alt,
                Colors.blue,
                () {
                  context.push(
                    '/${widget.user.companyName}/sales/list',
                    extra: {'user': widget.user},
                  );
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActionButton(
    String label,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color, width: 1.5),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 24),
            SizedBox(width: 8),
            googleInterText(
              label,
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentSalesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            googleInterText(
              'Recent Sales',
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
            if (_recentSales.isNotEmpty)
              TextButton(
                onPressed: () {
                  context.push(
                    '/${widget.user.companyName}/sales/list',
                    extra: {'user': widget.user},
                  );
                },
                child: Text('View All'),
              ),
          ],
        ),
        SizedBox(height: 12),
        if (_recentSales.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.all(32.0),
              child: Column(
                children: [
                  Icon(
                    Icons.receipt_long,
                    size: 64,
                    color: Colors.grey.shade400,
                  ),
                  SizedBox(height: 16),
                  googleInterText(
                    'No recent sales',
                    fontSize: 16,
                    color: Colors.grey.shade600,
                  ),
                ],
              ),
            ),
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: NeverScrollableScrollPhysics(),
            itemCount: _recentSales.length,
            itemBuilder: (context, index) {
              final sale = _recentSales[index];
              return _buildRecentSaleCard(sale);
            },
          ),
      ],
    );
  }

  Widget _buildRecentSaleCard(SaleModelApi sale) {
    return Card(
      margin: EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: () {
          context.push(
            '/${widget.user.companyName}/sales/${sale.id}',
            extra: {'user': widget.user, 'sale': sale},
          );
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _getPaymentStatusColor(
                    sale.paymentStatus,
                  ).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.receipt,
                  color: _getPaymentStatusColor(sale.paymentStatus),
                  size: 24,
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    googleInterText(
                      'Invoice #${sale.invoiceNo ?? "N/A"}',
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                    SizedBox(height: 4),
                    googleInterText(
                      sale.billedTo,
                      fontSize: 14,
                      color: Colors.grey.shade600,
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  googleInterText(
                    '₹${sale.grandTotal.toStringAsFixed(2)}',
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.green.shade700,
                  ),
                  SizedBox(height: 4),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: _getPaymentStatusColor(
                        sale.paymentStatus,
                      ).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _getPaymentStatusColor(sale.paymentStatus),
                      ),
                    ),
                    child: googleInterText(
                      sale.paymentStatus,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: _getPaymentStatusColor(sale.paymentStatus),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getPaymentStatusColor(String paymentStatus) {
    switch (paymentStatus) {
      case 'Paid':
        return Colors.green;
      case 'Unpaid':
        return Colors.red;
      case 'Partial':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }
}
