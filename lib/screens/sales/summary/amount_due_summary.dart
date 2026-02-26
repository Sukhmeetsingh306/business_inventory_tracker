import 'package:flutter/material.dart';

import '../../../api/controllers/sales_controller_api.dart';
import '../../../api/model/login_model_api.dart';
import '../../../api/model/sales_model_api.dart';
import '../../../globals_variables.dart';
import '../../../utils/code/resuable_sale_code.dart';
import '../../../utils/code/sales_fun_code.dart';
import '../../../utils/fonts/google_fonts_utils.dart';
import '../../../utils/form/textForm_form.dart';
import '../../../utils/theme/color/color_theme.dart';
import '../sale_dashboard_screen.dart';

class AmountDueSummary extends StatefulWidget {
  final LoginModelApi user;
  const AmountDueSummary({super.key, required this.user});

  static String routeName(String companyName) =>
      "/sales-Detail/$companyName/amount-due-summary";

  @override
  State<AmountDueSummary> createState() => _AmountDueSummaryState();
}

class _AmountDueSummaryState extends State<AmountDueSummary> {
  final SalesControllersApi _salesController = SalesControllersApi();
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  int lastNotifiedValue = -1;

  bool _isLoading = true;

  String searchQuery = "";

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
              'Amount Due',
              '₹${(summaryData['totalDue'] ?? 0).toStringAsFixed(2)}',
              Icons.pending_actions,
              Colors.orange,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildNoDueUI() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.check_circle_outline,
            size: 60,
            color: Colors.green.shade400,
          ),
          const SizedBox(height: 12),
          googleInterText(
            "No Pending Payments 🎉",
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
          const SizedBox(height: 6),
          googleInterText(
            "All sales are fully paid.",
            fontSize: 14,
            color: Colors.grey,
          ),
        ],
      ),
    );
  }

  Widget _buildSalesList() {
    if (_filteredSales.isEmpty) {
      return _buildNoDueUI();
    }

    return ListView.builder(
      controller: _scrollController,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _filteredSales.length,
      itemBuilder: (context, index) {
        final sale = _filteredSales[index];
        return buildSaleCard(context: context, sale: sale, user: widget.user);
      },
    );
  }

  Widget _buildWeb(bool isLargeScreen) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: SingleChildScrollView(
            child: Column(
              children: [
                if (_summary != null) ...[
                  _buildSummarySection(),
                  const SizedBox(height: 20),
                ],
              ],
            ),
          ),
        ),
        Container(
          width: 2,
          margin: const EdgeInsets.symmetric(horizontal: 16),
          color: Colors.transparent,
        ),
        Expanded(
          flex: 8,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              /// Title
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: googleInterText(
                  'Due Amount From Sales',
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),

              /// Search Field
              textFormField(
                _searchController,
                (val) => null,
                hintText: "Search by Invoice or Customer...",
                onChanged: _applySearchFilter,
              ),

              const SizedBox(height: 10),

              /// Only this scrolls
              Expanded(
                child: SingleChildScrollView(
                  child: _filteredSales.isEmpty
                      ? _buildEmptySearchUI()
                      : _buildSalesList(),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMobile(bool isLargeScreen) {
    return Column(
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
        Expanded(
          child: _filteredSales.isEmpty
              ? _buildEmptySearchUI()
              : SingleChildScrollView(child: _buildSalesList()),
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

  Widget _buildBody() {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: AppBar(
        backgroundColor: ColorTheme.color.warehouseBackgroundColor,
        title: googleInterText(
          "Amount Due",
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
              padding: const EdgeInsets.all(16.0),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final bool isLargeScreen = constraints.maxWidth > 970;

                  return RefreshIndicator(
                    onRefresh: _loadSales,
                    child: isLargeScreen
                        ? _buildWeb(isLargeScreen)
                        : _buildMobile(isLargeScreen),
                  );
                },
              ),
            ),
    );
  }
}
