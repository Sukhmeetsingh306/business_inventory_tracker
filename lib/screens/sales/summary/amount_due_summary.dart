import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../api/controllers/product_controllers_api.dart';
import '../../../api/controllers/sales_controller_api.dart';
import '../../../api/model/login_model_api.dart';
import '../../../api/model/product_model_api.dart';
import '../../../api/model/sales_model_api.dart';
import '../../../globals_variables.dart';
import '../../../utils/code/sales_fun_code.dart';
import '../../../utils/fonts/google_fonts_utils.dart';
import '../../../utils/theme/color/color_theme.dart';
import '../sale_dashboard_screen.dart';
import 'item_sold_summary.dart';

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
  final ProductControllersApi _productController = ProductControllersApi();
  final TextEditingController _searchController = TextEditingController();

  int lastNotifiedValue = -1;

  bool _isLoading = true;

  Map<String, dynamic>? _summary;
  Map<String, double> _productTotals = {};
  Map<String, String> _productUnits = {};
  Map<String, List<ProductSaleDetail>> _productInvoiceDetails = {};
  Map<String, double> _filteredProductTotals = {};
  Map<String, List<ProductSaleDetail>> _filteredProductInvoiceDetails = {};
  Map<String, ProductModelApi> _productDetails = {};

  List<SaleModelApi> _recentSales = [];

  String _searchQuery = "";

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
        _recentSales = recentSales;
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

      _calculateTotals(sales);

      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("Error loading sales: $e");
      setState(() => _isLoading = false);
    }
  }

  void _applySearchFilter(String query) {
    _searchQuery = query.toLowerCase();

    if (_searchQuery.isEmpty) {
      setState(() {
        _filteredProductTotals = Map.from(_productTotals);
        _filteredProductInvoiceDetails = Map.from(_productInvoiceDetails);
      });
      return;
    }

    final filteredTotals = <String, double>{};
    final filteredInvoices = <String, List<ProductSaleDetail>>{};

    _productTotals.forEach((productName, totalQty) {
      if (productName.toLowerCase().contains(_searchQuery)) {
        filteredTotals[productName] = totalQty;
        filteredInvoices[productName] = _productInvoiceDetails[productName]!;
      }
    });

    setState(() {
      _filteredProductTotals = filteredTotals;
      _filteredProductInvoiceDetails = filteredInvoices;
    });
  }

  Future<void> _calculateTotals(List<SaleModelApi> sales) async {
    final Map<String, double> totals = {};
    final Map<String, String> units = {};
    final Map<String, List<ProductSaleDetail>> invoiceMap = {};

    final Set<String> productIds = {};

    for (final sale in sales) {
      if (sale.status == "Cancelled") continue;

      for (final item in sale.items) {
        final productId = item.productId; // IMPORTANT
        final productName = item.description;
        final qty = item.quantity;
        final unit = item.unit;

        productIds.add(productId);

        totals[productId] = (totals[productId] ?? 0) + qty;
        units[productId] = unit;

        invoiceMap.putIfAbsent(productId, () => []);

        invoiceMap[productId]!.add(
          ProductSaleDetail(
            productId: productId,
            productName: productName,
            invoiceNo: sale.invoiceNo ?? "N/A",
            quantity: qty,
            unit: unit,
            date: sale.invoiceDate,
          ),
        );
      }
    }

    _productTotals = totals;
    _productUnits = units;
    _productInvoiceDetails = invoiceMap;

    await _fetchProductDetails(productIds);

    _applySearchFilter("");
  }

  Future<void> _fetchProductDetails(Set<String> productIds) async {
    final Map<String, ProductModelApi> details = {};

    for (final productId in productIds) {
      final product = await _productController.fetchProductById(
        context,
        productId,
      );

      if (product != null) {
        details[productId] = product;
      }
    }

    setState(() {
      _productDetails = details;
    });
  }

  String formatQuantityWithUnit(num qty, String? unit) {
    final quantityStr = qty
        .toStringAsFixed(6)
        .replaceAll(RegExp(r'\.?0+$'), '');

    if (unit == null || unit.isEmpty) return quantityStr;

    return "$quantityStr $unit";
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

  Widget _buildWeb(bool isLargeScreen) {
    return Container();
  }

  Widget _buildMobile(bool isLargeScreen) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        if (_summary != null) ...[
          _buildSummarySection(),
          const SizedBox(height: 20),
        ],
      ],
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
          : _productTotals.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(16.0),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final bool isLargeScreen = constraints.maxWidth > 970;
                  return RefreshIndicator(
                    onRefresh: () async {
                      /* your refresh logic */
                    },
                    child: buildNoItemsSoldUI(
                      isLargeScreen,
                      onPressed: () {
                        if (kIsWeb) {
                          context.go(
                            '/${widget.user.companyName}/sales/add-sale',
                            extra: {'user': widget.user},
                          );
                        } else {
                          context.push(
                            '/${widget.user.companyName}/sales/add-sale',
                            extra: {'user': widget.user},
                          );
                        }
                      },
                    ), // Pass the flag here
                  );
                },
              ),
            )
          : Padding(
              padding: const EdgeInsets.all(16.0),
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
    );
  }
}
