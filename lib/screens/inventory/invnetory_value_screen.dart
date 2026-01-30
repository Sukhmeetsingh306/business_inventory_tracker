import 'package:flutter/material.dart';

import '../../api/controllers/product_controllers_api.dart';
import '../../api/model/login_model_api.dart';
import '../../api/model/product_model_api.dart';
import '../../utils/fonts/google_fonts_utils.dart';
import '../../utils/space_widget_utils.dart';
import '../../utils/theme/color/color_theme.dart';

class InventoryValueScreen extends StatefulWidget {
  final LoginModelApi user;
  final List<ProductModelApi>? products;

  const InventoryValueScreen({
    super.key,
    required this.user,
    required this.products,
  });

  static String routeName(String companyName) =>
      '/$companyName/company-stock-value';

  @override
  State<InventoryValueScreen> createState() => _InventoryValueScreenState();
}

class _InventoryValueScreenState extends State<InventoryValueScreen>
    with AutomaticKeepAliveClientMixin<InventoryValueScreen> {
  // Cache for company totals to preserve data on rebuild
  Map<String, Map<String, double>>? _cachedCompanyTotals;

  final ProductControllersApi _productControllerApi = ProductControllersApi();

  late List<ProductModelApi> _products;
  bool _isLoading = false;
  String? _errorMessage;
  bool _productsLoaded = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _products = [];
    if (!_productsLoaded) {
      _loadProducts();
      _productsLoaded = true;
    }
  }

  Future<void> _loadProducts() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final products = await _productControllerApi.fetchProducts(context);
      final computedCompanyTotals = _computeCompanyTotals(products);

      setState(() {
        _products = products;
        _cachedCompanyTotals = computedCompanyTotals;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  Map<String, Map<String, double>> _computeCompanyTotals(
    List<ProductModelApi> products,
  ) {
    Map<String, Map<String, double>> map = {};
    for (var p in products) {
      double subtotal = p.price * p.stock;
      double sgstAmount = (p.sgst * p.price * p.stock) / 100;
      double cgstAmount = (p.cgst * p.price * p.stock) / 100;
      double total = subtotal + sgstAmount + cgstAmount;
      final cName = p.companyName.isEmpty ? 'Unknown' : p.companyName;

      if (!map.containsKey(cName)) {
        map[cName] = {
          'subtotalWithoutTax': 0.0,
          'sgst': 0.0,
          'cgst': 0.0,
          'totalWithTax': 0.0,
        };
      }
      map[cName]!['subtotalWithoutTax'] =
          map[cName]!['subtotalWithoutTax']! + subtotal;
      map[cName]!['sgst'] = map[cName]!['sgst']! + sgstAmount;
      map[cName]!['cgst'] = map[cName]!['cgst']! + cgstAmount;
      map[cName]!['totalWithTax'] = map[cName]!['totalWithTax']! + total;
    }
    return map;
  }

  double get totalValueWithGst =>
      _products.fold(0, (sum, p) => sum + (p.priceWithGst * p.stock));

  double get totalValueWithoutGst =>
      _products.fold(0, (sum, p) => sum + (p.price * p.stock));

  double get totalSgstAmount => _products.fold(
    0,
    (sum, p) => sum + (((p.sgst) * p.price * p.stock) / 100),
  );

  double get totalCgstAmount => _products.fold(
    0,
    (sum, p) => sum + (((p.cgst) * p.price * p.stock) / 100),
  );

  double get totalGstAmount => _products.fold(
    0,
    (sum, p) => sum + ((p.sgst + p.cgst) * p.price * p.stock) / 100,
  );

  double get totalValuePieces => _products
      .where((p) => p.unit == 'pieces')
      .fold(0, (sum, p) => sum + (p.priceWithGst * p.stock));

  double get totalValueWeight {
    double total = 0.0;
    for (var p in _products) {
      double stockKg = 0.0;
      switch (p.unit) {
        case 'kg':
          stockKg = p.stock;
          break;
        case 'g':
          stockKg = p.stock / 1000;
          break;
        case 'mg':
          stockKg = p.stock / 1000000;
          break;
        default:
          continue;
      }
      total += stockKg * p.priceWithGst;
    }
    return total;
  }

  Card _totalValueTax() {
    return Card(
      color: ColorTheme.color.textWhiteColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.symmetric(vertical: 8),
      elevation: 5,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            googleInterText(
              'Total GST Amount (CGST + SGST)',
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                googleInterText(
                  'Base Price ',
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey.shade800,
                ),
                googleInterText(
                  totalValueWithoutGst.toStringAsFixed(2),
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: ColorTheme.color.warehouseBackgroundColor,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                googleInterText(
                  'CGST Amount ',
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey.shade800,
                ),
                googleInterText(
                  totalCgstAmount.toStringAsFixed(2),
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: ColorTheme.color.warehouseBackgroundColor,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                googleInterText(
                  'SGST Amount ',
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey.shade800,
                ),
                googleInterText(
                  totalSgstAmount.toStringAsFixed(2),
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: ColorTheme.color.warehouseBackgroundColor,
                ),
              ],
            ),
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                googleInterText(
                  'Total GST Amount ',
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
                googleInterText(
                  '₹${totalValueWithGst.toStringAsFixed(2)}',
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: ColorTheme.color.warehouseBackgroundColor,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMainBodyWeb(bool isLargeScreen, bool isLargeScreenWeb) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SizedBox(
          height: constraints.maxHeight, // fills available height
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // LEFT – static
              Expanded(
                flex: 5,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: googleInterText(
                        'Value of Company Stock',
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildStatCard('Total Value (with GST)', totalValueWithGst),
                    _buildStatCard(
                      'Total Value (without GST)',
                      totalValueWithoutGst,
                    ),
                    _totalValueTax(),
                    _buildStatCard(
                      'Total Value of Weight Stock (with GST)',
                      totalValueWeight,
                    ),
                  ],
                ),
              ),

              Container(
                width: 2,
                margin: const EdgeInsets.symmetric(horizontal: 16),
                color: Colors.transparent,
              ),
              // RIGHT – independently scrollable
              Expanded(
                flex: 5,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: googleInterText(
                        'Value by Company',
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // 📜 Scrollable list area
                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ..._cachedCompanyTotals?.entries.map((entry) {
                                  final company = entry.key;
                                  final totals = entry.value;
                                  return Card(
                                    margin: const EdgeInsets.symmetric(
                                      vertical: 8,
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          googleInterText(
                                            company,
                                            fontSize: 18,
                                            fontWeight: FontWeight.w700,
                                          ),
                                          const SizedBox(height: 8),
                                          _buildDetailRow(
                                            'Subtotal (without tax)',
                                            totals['subtotalWithoutTax']!,
                                          ),
                                          _buildDetailRow(
                                            'SGST',
                                            totals['sgst']!,
                                          ),
                                          _buildDetailRow(
                                            'CGST',
                                            totals['cgst']!,
                                          ),
                                          const Divider(height: 20),
                                          _buildDetailRow(
                                            'Total Value (with tax)',
                                            totals['totalWithTax']!,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                }).toList() ??
                                const [SizedBox()],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMainBodyMobile(bool isLargeScreen, bool isLargeScreenWeb) {
    return Column(
      children: [
        _buildStatCard('Total Value (with GST)', totalValueWithGst),
        _buildStatCard('Total Value (without GST)', totalValueWithoutGst),
        _totalValueTax(), // _buildStatCard(
        //   'Total Value of Pieces Stock (with GST)',
        //   totalValuePieces,
        // ),
        _buildStatCard(
          'Total Value of Weight Stock (with GST)',
          totalValueWeight,
        ),
        const SizedBox(height: 24),
        googleInterText(
          'Value by Company',
          fontSize: 22,
          fontWeight: FontWeight.bold,
        ),
        const SizedBox(height: 12),
        ..._cachedCompanyTotals?.entries.map((entry) {
              final company = entry.key;
              final totals = entry.value;
              return Card(
                margin: const EdgeInsets.symmetric(vertical: 8),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      googleInterText(
                        company,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                      const SizedBox(height: 8),
                      _buildDetailRow(
                        'Subtotal (without tax)',
                        totals['subtotalWithoutTax']!,
                      ),
                      _buildDetailRow('SGST', totals['sgst']!),
                      _buildDetailRow('CGST', totals['cgst']!),
                      const Divider(height: 20),
                      _buildDetailRow(
                        'Total Value (with tax)',
                        totals['totalWithTax']!,
                        fontWeight: FontWeight.bold,
                      ),
                    ],
                  ),
                ),
              );
            }).toList() ??
            [const SizedBox()],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    // debugPrint(
    //   'InventoryValueScreen: build called, products length: ${_products.length}',
    // );
    super.build(context);
    return Scaffold(
      appBar: AppBar(
        title: googleInterText(
          'Inventory Value Details',
          color: ColorTheme.color.textWhiteColor,
          fontWeight: FontWeight.w700,
          fontSize: 20,
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 6,
        centerTitle: true,
        backgroundColor: ColorTheme.color.warehouseBackgroundColor,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            tooltip: 'Reload Data',
            onPressed: _loadProducts,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
          ? Center(child: Text('Error: $_errorMessage'))
          : Padding(
              padding: const EdgeInsets.all(16),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  bool isLargeScreen = constraints.maxWidth > 900;
                  bool isLargeScreenWeb = constraints.maxWidth > 450;

                  return isLargeScreen
                      // 🌐 WEB: no outer scroll
                      ? ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1600),
                          child: _buildMainBodyWeb(
                            isLargeScreen,
                            isLargeScreenWeb,
                          ),
                        )
                      // 📱 MOBILE: keep existing scroll behavior
                      : SafeArea(
                          child: SingleChildScrollView(
                            padding: EdgeInsets.only(
                              bottom: MediaQuery.of(context).viewInsets.bottom,
                            ),
                            child: _buildMainBodyMobile(
                              isLargeScreen,
                              isLargeScreenWeb,
                            ),
                          ),
                        );
                },
              ),
            ),
    );
  }

  Widget _buildStatCard(String title, double value) {
    return Card(
      color: ColorTheme.color.textWhiteColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.symmetric(vertical: 8),
      elevation: 5,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            googleInterText(title, fontSize: 16, fontWeight: FontWeight.w600),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: googleInterText(
                    'Amount: ',
                    fontSize: 18,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey.shade800,
                  ),
                ),
                googleInterText(
                  '₹${value.toStringAsFixed(2)}',
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: ColorTheme.color.warehouseBackgroundColor,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, double value, {FontWeight? fontWeight}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: googleInterText(
              label,
              fontSize: 14,
              color: Colors.grey.shade700,
            ),
          ),
          googleInterText(
            '₹${value.toStringAsFixed(2)}',
            fontSize: 14,
            fontWeight: fontWeight ?? FontWeight.w600,
            color: fontWeight != null ? Colors.black87 : Colors.grey.shade800,
          ),
        ],
      ),
    );
  }
}


// fix this screen as doing auto reload of products every time the screen is rebuilt