import 'package:business_inventory_app/api/model/login_model_api.dart';
import 'package:flutter/material.dart';

import '../../../api/controllers/sales_controller_api.dart';
import '../../../api/model/sales_model_api.dart';
import '../../../globals_variables.dart';
import '../../../utils/code/sales_fun_code.dart';
import '../../../utils/fonts/google_fonts_utils.dart';
import '../../../utils/form/textForm_form.dart';
import '../../../utils/theme/color/color_theme.dart';
import '../sale_dashboard_screen.dart';

class TotalRevenueSummary extends StatefulWidget {
  final LoginModelApi user;
  const TotalRevenueSummary({super.key, required this.user});

  static String routeName(String companyName) =>
      "/sales-Detail/$companyName/total-revenue-summary";

  @override
  State<TotalRevenueSummary> createState() => _TotalRevenueSummaryState();
}

class _TotalRevenueSummaryState extends State<TotalRevenueSummary> {
  final SalesControllersApi _salesController = SalesControllersApi();
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  int lastNotifiedValue = -1;

  bool _isLoading = true;

  Map<String, dynamic>? _summary;
  List<SaleModelApi> _filteredSales = [];
  List<SaleModelApi> recentSalesS = [];
  List<SaleModelApi> _sales = [];

  @override
  void initState() {
    super.initState();
    _loadSales();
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
        limit: 10,
      );

      setState(() {
        _summary = summary;
        recentSalesS = recentSales;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading dashboard: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadSales() async {
    setState(() => _isLoading = true);

    try {
      final sales = await _salesController.fetchSales(
        context: context,
        webUri: webUri,
        limit: 1000,
      );

      final dueSales = sales.where((sale) {
        return sale.status != "Cancelled" &&
            (sale.paymentStatus == "Partial" || sale.paymentStatus == "Unpaid");
      }).toList();

      /// Optional: Sort highest due first
      dueSales.sort((a, b) => b.dueAmount.compareTo(a.dueAmount));

      setState(() {
        _sales = sales;
        _filteredSales = dueSales;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("Error loading sales: $e");
      setState(() => _isLoading = false);
    }
  }

  void _applySearchFilter(String query) {
    final lowerQuery = query.toLowerCase();

    if (lowerQuery.isEmpty) {
      setState(() {
        _filteredSales = _sales.where((sale) {
          return sale.status != "Cancelled" &&
              (sale.paymentStatus == "Partial" ||
                  sale.paymentStatus == "Unpaid");
        }).toList();
      });
      return;
    }

    setState(() {
      _filteredSales = _sales.where((sale) {
        return (sale.invoiceNo!.toLowerCase().contains(lowerQuery) ||
                sale.customerName!.toLowerCase().contains(lowerQuery) ||
                sale.paymentStatus.toLowerCase().contains(lowerQuery)) &&
            sale.status != "Cancelled" &&
            (sale.paymentStatus == "Partial" || sale.paymentStatus == "Unpaid");
      }).toList();
    });
  }

  Widget _buildSummarySection() {
    final summaryData = _summary ?? {};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        googleInterText(
          'Sales Summary',
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),

        const SizedBox(height: 12),

        GridView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 280,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.5,
          ),
          children: [
            buildStatCard(
              'Total Revenue',
              '₹${(summaryData['totalRevenue'] ?? 0).toStringAsFixed(2)}',
              Icons.currency_rupee,
              Colors.green,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildBody() {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: AppBar(
        backgroundColor: ColorTheme.color.warehouseBackgroundColor,
        title: googleInterText(
          "Revenue Summary",
          color: ColorTheme.color.textWhiteColor,
          fontWeight: FontWeight.w700,
          fontSize: 24,
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 6,
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_summary != null) ...[
                    _buildSummarySection(),
                    const SizedBox(height: 20),
                  ],
                  const Divider(),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                    child: googleInterText(
                      'Due Amount From Sales',
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  textFormField(
                    _searchController,
                    (val) => null,
                    hintText: "Search by Invoice or Customer...",
                    onChanged: _applySearchFilter,
                  ),

                  const SizedBox(height: 10),
                ],
              ),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: SalesNotifier.notifier,
      builder: (_, value, ___) {
        if (value != lastNotifiedValue) {
          lastNotifiedValue = value;
        }
        return _buildBody();
      },
    );
  }
}
