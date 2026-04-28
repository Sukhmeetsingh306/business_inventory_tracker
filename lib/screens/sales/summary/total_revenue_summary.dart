import 'package:business_inventory_app/api/model/login_model_api.dart';
import 'package:flutter/material.dart';

import '../../../api/controllers/sales_controller_api.dart';
import '../../../api/model/sales_model_api.dart';
import '../../../globals_variables.dart';
import '../../../utils/code/reuseable_sale_code.dart';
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

      final confirmedSales = sales
          .where((sale) => sale.status == "Confirmed")
          .toList();

      double totalRevenue = 0;
      double collectedRevenue = 0;
      double outstandingRevenue = 0;

      for (var sale in confirmedSales) {
        totalRevenue += sale.grandTotal;

        if (sale.paymentStatus == "Paid") {
          collectedRevenue += sale.grandTotal;
        } else if (sale.paymentStatus == "Partial") {
          collectedRevenue += sale.paidAmount;
          outstandingRevenue += sale.dueAmount;
        } else if (sale.paymentStatus == "Unpaid") {
          outstandingRevenue += sale.grandTotal;
        }
      }

      setState(() {
        _sales = confirmedSales;
        _filteredSales = confirmedSales;

        _summary = {
          "totalRevenue": totalRevenue,
          "collectedRevenue": collectedRevenue,
          "outstandingRevenue": outstandingRevenue,
        };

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
        _filteredSales = _sales;
      });
      return;
    }

    setState(() {
      _filteredSales = _sales.where((sale) {
        return sale.invoiceNo!.toLowerCase().contains(lowerQuery) ||
            sale.customerName!.toLowerCase().contains(lowerQuery) ||
            sale.paymentStatus.toLowerCase().contains(lowerQuery);
      }).toList();
    });
  }

  Widget _buildSummarySection() {
    final summaryData = _summary ?? {};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        googleInterText(
          'Revenue Overview',
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
        const SizedBox(height: 12),

        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 280,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.5,
          ),
          itemCount: 3,
          itemBuilder: (context, index) {
            final items = [
              buildStatCard(
                'Total Revenue',
                '₹${(summaryData['totalRevenue'] ?? 0).toStringAsFixed(2)}',
                Icons.currency_rupee,
                Colors.green,
              ),

              buildStatCard(
                'Collected Amount',
                '₹${(summaryData['totalPaid'] ?? 0).toStringAsFixed(2)}',
                Icons.account_balance_wallet,
                Colors.blue,
              ),

              buildStatCard(
                'Outstanding Revenue',
                '₹${(summaryData['totalDue'] ?? 0).toStringAsFixed(2)}',
                Icons.pending_actions,
                Colors.orange,
              ),
            ];
            return items[index];
          },
        ),
      ],
    );
  }

  Widget _buildEmptySearchUI() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off, size: 50, color: Colors.grey.shade400),
          const SizedBox(height: 12),
          googleInterText(
            "No matching sales found",
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
          const SizedBox(height: 6),
          googleInterText(
            "Try a different invoice or customer name",
            fontSize: 13,
            color: Colors.grey,
          ),
        ],
      ),
    );
  }

  Widget _buildMobile(bool isLargeScreen) {
    return SingleChildScrollView(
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
              'Revenue Sales',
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

          _filteredSales.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 40),
                  child: _buildEmptySearchUI(),
                )
              : ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _filteredSales.length,
                  itemBuilder: (context, index) {
                    final sale = _filteredSales[index];
                    return buildSaleCard(
                      context: context,
                      sale: sale,
                      user: widget.user,
                    );
                  },
                ),
        ],
      ),
    );
  }

  Widget _buildWeb(bool isLargeScreen) {
    return Padding(
      padding: const EdgeInsets.all(18.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 4, child: _buildSummarySection()),
          Container(
            width: 2,
            margin: const EdgeInsets.symmetric(horizontal: 16),
            color: Colors.transparent,
          ),
          Expanded(
            flex: 6,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                /// Title
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: googleInterText(
                    'Revenue Sales',
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                /// Search
                textFormField(
                  _searchController,
                  (val) => null,
                  hintText: "Search by Invoice or Customer...",
                  onChanged: _applySearchFilter,
                ),

                const SizedBox(height: 10),

                Expanded(
                  child: _filteredSales.isEmpty
                      ? Center(child: _buildEmptySearchUI())
                      : ListView.builder(
                          controller: _scrollController,
                          itemCount: _filteredSales.length,
                          itemBuilder: (context, index) {
                            final sale = _filteredSales[index];
                            return buildSaleCard(
                              context: context,
                              sale: sale,
                              user: widget.user,
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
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
          : GestureDetector(
              onTap: () => FocusScope.of(context).unfocus(),
              child: SafeArea(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final bool isLargeScreen = constraints.maxWidth > 970;

                    return RefreshIndicator(
                      onRefresh: _loadDashboardData,
                      child: isLargeScreen
                          ? _buildWeb(isLargeScreen)
                          : _buildMobile(isLargeScreen),
                    );
                  },
                ),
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
