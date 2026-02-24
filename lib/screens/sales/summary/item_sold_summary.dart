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
  Map<String, String> _productUnits = {};
  Map<String, List<ProductSaleDetail>> _productInvoiceDetails = {};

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
    final Map<String, String> units = {};
    final Map<String, List<ProductSaleDetail>> invoiceMap = {};

    for (final sale in sales) {
      if (sale.status == "Cancelled") continue;

      for (final item in sale.items) {
        final productName = item.description;
        final qty = item.quantity;
        final unit = item.unit;

        /// total qty
        totals[productName] = (totals[productName] ?? 0) + qty;

        /// store unit
        units[productName] = unit;

        /// invoice detail
        invoiceMap.putIfAbsent(productName, () => []);

        invoiceMap[productName]!.add(
          ProductSaleDetail(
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
                final totalQty = _productTotals[productName]!;
                final invoiceList = _productInvoiceDetails[productName]!;
                final unit = _productUnits[productName] ?? "";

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

                    children: invoiceList.map((detail) {
                      return ListTile(
                        leading: Padding(
                          padding: EdgeInsets.only(left: 8),
                          child: const Icon(Icons.receipt_long),
                        ),

                        title: Padding(
                          padding: EdgeInsets.only(left: 8),
                          child: googleInterText(
                            "Invoice #${detail.invoiceNo}",
                            fontWeight: FontWeight.w500,
                            fontSize: 14,
                          ),
                        ),

                        subtitle: detail.date != null
                            ? Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 0,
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
                    }).toList(),
                  ),
                );
              },
            ),
    );
  }
}

class ProductSaleDetail {
  final String invoiceNo;
  final double quantity;
  final DateTime? date;
  final String unit;

  ProductSaleDetail({
    required this.invoiceNo,
    required this.quantity,
    required this.unit,
    this.date,
  });
}
