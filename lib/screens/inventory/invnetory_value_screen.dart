import 'package:flutter/material.dart';

import '../../api/controllers/product_controllers_api.dart';
import '../../api/model/login_model_api.dart';
import '../../api/model/product_model_api.dart';
import '../../utils/fonts/google_fonts_utils.dart';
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
      double tax = (p.sgst + p.cgst) * p.price * p.stock / 100;
      double total = subtotal + tax;
      final cName = p.companyName.isEmpty ? 'Unknown' : p.companyName;

      if (!map.containsKey(cName)) {
        map[cName] = {
          'subtotalWithoutTax': 0.0,
          'totalTax': 0.0,
          'totalWithTax': 0.0,
        };
      }
      map[cName]!['subtotalWithoutTax'] =
          map[cName]!['subtotalWithoutTax']! + subtotal;
      map[cName]!['totalTax'] = map[cName]!['totalTax']! + tax;
      map[cName]!['totalWithTax'] = map[cName]!['totalWithTax']! + total;
    }
    return map;
  }

  double get totalValueWithGst =>
      _products.fold(0, (sum, p) => sum + (p.priceWithGst * p.stock));

  double get totalValueWithoutGst =>
      _products.fold(0, (sum, p) => sum + (p.price * p.stock));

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

  @override
  Widget build(BuildContext context) {
    debugPrint(
      'InventoryValueScreen: build called, products length: ${_products.length}',
    );
    super.build(context);
    return Scaffold(
      appBar: AppBar(
        title: googleInterText('Inventory Value Details'),
        backgroundColor: ColorTheme.color.warehouseBackgroundColor,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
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
              child: ListView(
                children: [
                  _buildStatCard('Total Value (with GST)', totalValueWithGst),
                  _buildStatCard(
                    'Total Value (without GST)',
                    totalValueWithoutGst,
                  ),
                  _buildStatCard(
                    'Total GST Amount (CGST + SGST)',
                    totalGstAmount,
                  ),
                  _buildStatCard(
                    'Total Value of Pieces Stock',
                    totalValuePieces,
                  ),
                  _buildStatCard(
                    'Total Value of Weight Stock',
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
                                _buildDetailRow(
                                  'Total Tax',
                                  totals['totalTax']!,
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
                      [const SizedBox()],
                ],
              ),
            ),
    );
  }

  Widget _buildStatCard(String title, double value) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.symmetric(vertical: 8),
      elevation: 4,
      child: ListTile(
        dense: true,
        title: googleInterText(
          title,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
        trailing: googleInterText(
          '₹${value.toStringAsFixed(2)}',
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, double value, {FontWeight? fontWeight}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          googleInterText(label, fontSize: 14),
          googleInterText(
            '₹${value.toStringAsFixed(2)}',
            fontSize: 14,
            fontWeight: fontWeight ?? FontWeight.normal,
          ),
        ],
      ),
    );
  }
}


// fix this screen as doing auto reload of products every time the screen is rebuilt