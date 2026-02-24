import 'package:flutter/material.dart';
import '../../../api/controllers/sales_controller_api.dart';
import '../../../api/model/login_model_api.dart';
import '../../../api/model/sales_model_api.dart';
import '../../../globals_variables.dart';
import '../../../utils/fonts/google_fonts_utils.dart';
import '../../../utils/theme/color/color_theme.dart';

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

  bool _isLoading = true;

  List<SaleModelApi> _sales = [];

  /// Product → Total Quantity Map
  Map<String, double> _productTotals = {};

  @override
  void initState() {
    super.initState();
    _loadSales();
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
        _sales = sales;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("Error loading sales: $e");
      setState(() => _isLoading = false);
    }
  }

  void _calculateTotals(List<SaleModelApi> sales) {
    final Map<String, double> totals = {};

    for (final sale in sales) {
      /// ignore cancelled
      if (sale.status == "Cancelled") continue;

      for (final item in sale.items) {
        final productName = item.description;

        final qty = item.quantity;

        totals[productName] = (totals[productName] ?? 0) + qty;
      }
    }

    _productTotals = totals;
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
      ),

      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _productTotals.isEmpty
          ? const Center(child: Text("No items sold"))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _productTotals.length,
              itemBuilder: (context, index) {
                final productName = _productTotals.keys.elementAt(index);

                final quantity = _productTotals[productName]!;

                return Card(
                  elevation: 3,
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.blue.shade100,
                      child: const Icon(Icons.inventory),
                    ),

                    title: googleInterText(
                      productName,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),

                    trailing: googleInterText(
                      quantity.toStringAsFixed(0),
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                );
              },
            ),
    );
  }
}
