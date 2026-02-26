import 'package:business_inventory_app/utils/form/textForm_form.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../api/controllers/product_controllers_api.dart';
import '../../../api/controllers/sales_controller_api.dart';
import '../../../api/model/login_model_api.dart';
import '../../../api/model/product_model_api.dart';
import '../../../api/model/sales_model_api.dart';
import '../../../globals_variables.dart';
import '../../../utils/fonts/google_fonts_utils.dart';
import '../../../utils/theme/color/color_theme.dart';
import '../sale_dashboard_screen.dart';

class ItemSoldSummary extends StatefulWidget {
  final LoginModelApi user;

  const ItemSoldSummary({super.key, required this.user});

  static String routeName(String companyName) =>
      "/sales-Detail/$companyName/total-sold-detail";

  @override
  State<ItemSoldSummary> createState() => _ItemSoldSummaryState();
}

class _ItemSoldSummaryState extends State<ItemSoldSummary> {
  final SalesControllersApi _salesController = SalesControllersApi();
  final ProductControllersApi _productController = ProductControllersApi();
  final TextEditingController _searchController = TextEditingController();

  ProductModelApi? _product;

  bool _isLoading = true;

  /// Product → Total Quantity Map
  Map<String, dynamic>? _summary;
  Map<String, double> _productTotals = {};
  Map<String, String> _productUnits = {};
  Map<String, List<ProductSaleDetail>> _productInvoiceDetails = {};
  Map<String, double> _filteredProductTotals = {};
  Map<String, List<ProductSaleDetail>> _filteredProductInvoiceDetails = {};
  Map<String, ProductModelApi> _productDetails = {};

  List<SaleModelApi> _recentSales = [];

  String _searchQuery = "";
  double get purchaseCost => _product?.purchaseCost ?? 0;
  double get cgstAmount => purchaseCost * (_product?.cgst ?? 0) / 100;
  double get sgstAmount => purchaseCost * (_product?.sgst ?? 0) / 100;
  double get totalGst => cgstAmount + sgstAmount;
  double get finalCost => purchaseCost + totalGst;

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
        Expanded(flex: 8, child: _list()),
      ],
    );
  }

  Widget _list() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        googleInterText(
          'Sold Products',
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),

        const SizedBox(height: 5),

        textFormField(
          _searchController,
          (val) => null,
          hintText: 'Search Product...',
          onChanged: _applySearchFilter,
        ),

        const SizedBox(height: 10),

        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(5),
            itemCount: _filteredProductTotals.length,
            itemBuilder: (context, index) {
              final productId = _filteredProductTotals.keys.elementAt(index);
              final totalQty = _filteredProductTotals[productId]!;
              final invoiceList = _filteredProductInvoiceDetails[productId]!;
              final product = _productDetails[productId];
              final productName =
                  product?.name ?? invoiceList.first.productName;
              final unit = _productUnits[productId] ?? "";
              final purchaseCost = product?.purchaseCost ?? 0;
              final cgstPercent = product?.cgst ?? 0;
              final sgstPercent = product?.sgst ?? 0;
              final cgstAmount = purchaseCost * cgstPercent / 100;
              final sgstAmount = purchaseCost * sgstPercent / 100;
              final totalGst = cgstAmount + sgstAmount;
              final finalPrice = purchaseCost + totalGst;

              return Card(
                elevation: 2,
                margin: const EdgeInsets.only(bottom: 16),
                child: ExpansionTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.blue.shade100,
                    child: const Icon(Icons.inventory),
                  ),

                  title: googleInterText(
                    productName,
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),

                  trailing: googleInterText(
                    formatQuantityWithUnit(totalQty, unit),
                    fontSize: 15,
                  ),

                  children: [
                    /// Invoice List
                    ...invoiceList.map((detail) {
                      return ListTile(
                        leading: const Padding(
                          padding: EdgeInsets.only(left: 8),
                          child: Icon(Icons.receipt_long),
                        ),

                        title: Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: googleInterText(
                            "Invoice #${detail.invoiceNo}",
                            fontWeight: FontWeight.w500,
                            fontSize: 14,
                          ),
                        ),

                        subtitle: detail.date != null
                            ? Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                                child: googleInterText(
                                  "${detail.date!.day}/${detail.date!.month}/${detail.date!.year}",
                                  fontSize: 12,
                                  color: Colors.grey,
                                ),
                              )
                            : null,

                        trailing: googleInterText(
                          formatQuantityWithUnit(detail.quantity, detail.unit),
                          fontWeight: FontWeight.bold,
                          color: Colors.blue,
                          fontSize: 14,
                        ),
                      );
                    }),

                    /// Divider
                    const Divider(thickness: 1, height: 20),

                    /// Product Details Section
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildDetailRow(
                            "Total Sold",
                            formatQuantityWithUnit(totalQty, unit),
                          ),
                          const SizedBox(height: 6),
                          _buildDetailRow(
                            "Number of Invoices",
                            invoiceList.length.toString(),
                          ),
                          const SizedBox(height: 6),
                          _buildDetailRow(
                            "Average per Invoice",
                            formatQuantityWithUnit(
                              totalQty / invoiceList.length,
                              unit,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Divider(),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: Column(
                        children: [
                          _buildDetailRow(
                            "Purchase Cost",
                            product != null
                                ? "₹${purchaseCost.toStringAsFixed(2)}"
                                : "Loading...",
                          ),

                          _buildDetailRow(
                            "CGST (${cgstPercent.toStringAsFixed(2)}%)",
                            product != null
                                ? "₹${cgstAmount.toStringAsFixed(2)}"
                                : "Loading...",
                          ),

                          _buildDetailRow(
                            "SGST (${sgstPercent.toStringAsFixed(2)}%)",
                            product != null
                                ? "₹${sgstAmount.toStringAsFixed(2)}"
                                : "Loading...",
                          ),
                          _buildDetailRow(
                            "Final Price (with GST)",
                            product != null
                                ? "₹${finalPrice.toStringAsFixed(2)}"
                                : "Loading...",
                          ),
                          _buildDetailRow(
                            "Product Code",
                            product?.code ?? "N/A",
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        googleInterText(label, fontSize: 13, color: Colors.grey.shade700),
        googleInterText(value, fontSize: 14, fontWeight: FontWeight.w600),
      ],
    );
  }

  Widget _buildMobile(bool isLargeScreen) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_summary != null) ...[_buildSummarySection()],

        const Divider(),
        const SizedBox(height: 5),
        Expanded(child: _list()),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: googleInterText(
          "Items Sold Summary",
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
        backgroundColor: ColorTheme.color.warehouseBackgroundColor,
        iconTheme: const IconThemeData(color: Colors.white),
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

class ProductSaleDetail {
  final String productId;
  final String productName;
  final String invoiceNo;
  final double quantity;
  final DateTime? date;
  final String unit;

  ProductSaleDetail({
    required this.productId,
    required this.productName,
    required this.invoiceNo,
    required this.quantity,
    required this.unit,
    this.date,
  });
}

Widget buildNoItemsSoldUI(bool isLargeScreen, {VoidCallback? onPressed}) {
  return Center(
    child: Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: isLargeScreen ? 700 : 350,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            /// Icon
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.inventory_2_outlined,
                size: 48,
                color: ColorTheme.color.warehouseBackgroundColor,
              ),
            ),

            const SizedBox(height: 20),

            /// Title
            googleInterText(
              "No Items Sold Yet",
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),

            const SizedBox(height: 8),

            /// Subtitle
            googleInterText(
              "Products will appear here once sales are created.",
              fontSize: 14,
              color: Colors.grey.shade600,
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 20),

            /// Optional action button
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: ColorTheme.color.warehouseBackgroundColor,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: onPressed,
              icon: const Icon(Icons.add, color: Colors.white),
              label: googleInterText(
                "Create Sale",
                color: Colors.white,
                fontWeight: FontWeight.w500,
                fontSize: 20,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
