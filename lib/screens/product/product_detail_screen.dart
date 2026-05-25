import 'package:business_inventory_app/utils/form/appTextButton_form.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:barcode_widget/barcode_widget.dart';
import 'package:printing/printing.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../api/controllers/product_controllers_api.dart';
import '../../api/model/login_model_api.dart';
import '../../api/model/product_model_api.dart';
import '../../globals_variables.dart';
import '../../utils/fonts/google_fonts_utils.dart';
import '../../utils/routes/navigation_helper.dart';
import '../../utils/theme/color/color_theme.dart';
import '../session/user_session.dart';
import 'edit_product_screen.dart';

class ProductDetailScreen extends StatefulWidget {
  final LoginModelApi user;
  final ProductModelApi product;

  const ProductDetailScreen({
    super.key,
    required this.user,
    required this.product,
  });

  static String routeName(String companyName, String productId) =>
      '/$companyName/product/$productId';
  static String routePath(String companyName, String productId) =>
      '/$companyName/product/$productId';

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  ProductModelApi? _product;
  LoginModelApi? _user;

  // Track editable current stock and unit to dynamically update pricing
  double currentStock = 0.0;
  double totalGST = 0.0;
  double cgst = 0;
  double sgst = 0;

  String currentUnit = 'pieces';

  final TextEditingController _kgController = TextEditingController(text: '0');
  final TextEditingController _gController = TextEditingController(text: '0');
  final TextEditingController _mgController = TextEditingController(text: '0');

  bool _loading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _user = widget.user;
    _product = widget.product;

    // Initialize stock & unit
    currentStock = _product!.stock;
    currentUnit = _product!.unit;

    _productControllersApi = ProductControllersApi();

    // For weight units, parse and display values as kg/g/mg
    if (currentUnit == 'kg' || currentUnit == 'g' || currentUnit == 'mg') {
      double stockInKg = currentStock;
      if (currentUnit == 'g') {
        stockInKg = currentStock / 1000;
      } else if (currentUnit == 'mg') {
        stockInKg = currentStock / 1000000;
      }

      int kgPart = stockInKg.floor();
      double decimalPart = stockInKg - kgPart;
      int gPart = (decimalPart * 1000).floor();
      int mgPart = ((stockInKg - kgPart - gPart / 1000) * 1000000).round();

      _kgController.text = kgPart.toString();
      _gController.text = gPart.toString();
      _mgController.text = mgPart.toString();

      if (widget.product.id.isNotEmpty) {
        _product = widget.product;
      } else {
        _loadUserAndProducts();
      }
    }
  }

  Future<void> _loadUserAndProducts() async {
    // Get user from session
    _user = UserSession.instance.value;
    _fetchProduct();
  }

  Future<void> _fetchProduct() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    try {
      final product = await _productControllersApi.fetchProductById(
        context,
        widget.product.id,
      );

      if (!mounted) return;

      setState(() {
        _product = product;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loading = false;
      });

      if (e.toString().contains('SESSION_EXPIRED')) {
        return;
      }

      setState(() {
        _errorMessage = e.toString();
      });
    }
  }

  @override
  void dispose() {
    _kgController.dispose();
    _gController.dispose();
    _mgController.dispose();
    super.dispose();
  }

  // Call this to update total weight in kg and sync currentStock & currentUnit
  // void _updateTotalWeight() {
  //   int kg = int.tryParse(_kgController.text) ?? 0;
  //   int g = int.tryParse(_gController.text) ?? 0;
  //   int mg = int.tryParse(_mgController.text) ?? 0;
  //   double totalKg = kg + (g / 1000) + (mg / 1000000);
  //   setState(() {
  //     currentStock = totalKg;
  //     currentUnit = 'kg';
  //   });
  // }

  void _showBarcodeDialog() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: googleInterText('Product Barcode & Bill'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            BarcodeWidget(
              barcode: Barcode.code128(),
              data: '${_product!.code}|${_product!.name}',
              width: 260,
              height: 100,
              drawText: true,
            ),
            const SizedBox(height: 16),
            _buildBarcodeInfo(),
          ],
        ),
        actions: [
          Row(
            children: [
              Expanded(
                child: AppTextButton(
                  buttonText: 'Cancel',
                  onPressed: () => Navigator.of(dialogContext).pop(),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: AppTextButton(
                  buttonText: 'Print',
                  onPressed: () async {
                    await _printBarcodeAndBill(_product!);

                    if (!mounted) return;
                    Navigator.of(context).pop();
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _printBarcodeAndBill(ProductModelApi product) async {
    final doc = pw.Document();
    final String barcodeData = '${product.code}||${product.name}';

    doc.addPage(
      pw.Page(
        build: (pw.Context context) {
          return pw.Column(
            mainAxisAlignment: pw.MainAxisAlignment.center,
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.BarcodeWidget(
                barcode: pw.Barcode.code128(),
                data: '${product.code}#${product.name}',
                width: 250,
                height: 80,
              ),

              pw.SizedBox(height: 5),
              pw.Text(
                product.priceWithGst.toStringAsFixed(2),
                style: pw.TextStyle(
                  fontSize: 20,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(onLayout: (format) async => doc.save());
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<LoginModelApi?>(
      valueListenable: UserSession.instance,
      builder: (context, user, _) {
        if (user == null) {
          Future.microtask(() {
            if (context.mounted) {
              context.go('/login-user');
            }
          });

          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        _user = user;
        return _buildMainContent();
      },
    );
  }

  Widget _buildMainContent() {
    bool isLowStock;
    if (_product!.unit == 'pieces') {
      isLowStock = _product!.stock < 10;
    } else {
      isLowStock = _product!.stock < 2.0; // below 2 kg
    }

    // Weight formatting
    String formattedWeight = '';
    if (currentUnit == 'kg' || currentUnit == 'g' || currentUnit == 'mg') {
      double stockInKg = currentStock;
      int kgPart = stockInKg.floor();
      double decimalPart = stockInKg - kgPart;
      int gPart = (decimalPart * 1000).floor();
      int mgPart = ((stockInKg - kgPart - gPart / 1000) * 1000000).round();

      final parts = <String>[];
      if (kgPart > 0) parts.add('$kgPart kg');
      if (gPart > 0) parts.add('$gPart g');
      if (mgPart > 0) parts.add('$mgPart mg');
      if (parts.isEmpty) parts.add('0 kg');
      formattedWeight = parts.join(' ');
    }

    double totalStockPrice = (_product!.price * currentStock);
    double totalCgstAmount = totalStockPrice * (cgst / 100);
    double totalSgstAmount = totalStockPrice * (sgst / 100);
    double purchaseCost = _product!.purchaseCost;

    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isLargeScreen = constraints.maxWidth > 900;

        return Scaffold(
          backgroundColor: const Color(0xFFF3F4F6),
          appBar: AppBar(
            backgroundColor: ColorTheme.color.warehouseBackgroundColor,
            title: googleInterText(
              _product!.name,
              color: ColorTheme.color.textWhiteColor,
              fontWeight: FontWeight.w700,
              fontSize: 20,
            ),
            iconTheme: const IconThemeData(color: Colors.white),
            elevation: 6,
            centerTitle: true,
            actions: [
              IconButton(
                icon: const Icon(Icons.edit, color: Colors.white),
                tooltip: 'Edit Product',
                // in ProductDetailScreen
                onPressed: () {
                  final path = EditProductScreen.routeName(
                    widget.user.companyName,
                    _product!.id,
                  );
                  if (NavigationHelper.isDesktopWeb(context)) {
                    context.replace(
                      path,
                      extra: {'user': widget.user, 'product': _product!},
                    );
                  } else {
                    context.push(
                      path,
                      extra: {'user': widget.user, 'product': _product!},
                    );
                  }
                },
              ),

              IconButton(
                icon: const Icon(Icons.delete, color: Colors.white),
                tooltip: 'Delete Product',
                onPressed: _showDeleteConfirmation,
              ),
            ],
          ),

          body: isLargeScreen
              ? _buildViewWeb(
                  isLowStock,
                  formattedWeight,
                  purchaseCost,
                  isLargeScreen,
                )
              : _buildMobileView(
                  isLowStock,
                  formattedWeight,
                  purchaseCost,
                  isLargeScreen,
                ),
        );
      },
    );
  }

  Widget _buildViewWeb(
    bool isLowStock,
    String formattedWeight,
    double purchaseCost,
    bool isLargeScreen,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // LEFT – main info
        Expanded(
          flex: 5,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeroSection(height: 350, isLargeScreen),
                _buildDetailsCard(),
              ],
            ),
          ),
        ),

        const SizedBox(width: 24),

        // RIGHT – stock & totals
        Expanded(
          flex: 5,
          child: SingleChildScrollView(
            child: Column(
              children: [
                _buildPricingCard(),
                _buildStockCard(isLowStock, formattedWeight),
                _buildStockTotalAmountCard(),
                _purchasePrice(purchaseCost),
                _buildAdditionalInfoCard(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMobileView(
    bool isLowStock,
    String formattedWeight,
    double purchaseCost,
    bool isLargeScreen,
  ) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeroSection(isLargeScreen),
          _buildDetailsCard(),
          _buildPricingCard(),
          _buildStockCard(isLowStock, formattedWeight),
          _buildStockTotalAmountCard(),
          _purchasePrice(purchaseCost),
          _buildAdditionalInfoCard(),
        ],
      ),
    );
  }

  Widget _buildBarcodeInfo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        googleInterText(
          'Product: ${_product!.name}',
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
        googleInterText('Code: ${_product!.code}', fontSize: 14),
        googleInterText(
          'Qty: ${_product!.stock} ${_product!.unit}',
          fontSize: 14,
        ),
        googleInterText(
          'Price (with GST): ₹${_product!.priceWithGst.toStringAsFixed(2)}',
          fontSize: 15,
          fontWeight: FontWeight.bold,
        ),
        googleInterText('Company: ${_product!.companyName}', fontSize: 13),
      ],
    );
  }

  Widget _buildHeroSection(bool isLargeScreen, {double? height}) {
    return Container(
      width: double.infinity,
      height: height,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            ColorTheme.color.warehouseBackgroundColor,
            ColorTheme.color.warehouseBackgroundColor.withOpacity(0.8),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        children: [
          Container(
            width: isLargeScreen ? 150 : 100,
            height: isLargeScreen ? 150 : 100,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Center(
              child: googleInterText(
                _product!.name.isNotEmpty
                    ? _product!.name[0].toUpperCase()
                    : 'P',
                fontSize: isLargeScreen ? 76 : 48,
                fontWeight: FontWeight.bold,
                color: ColorTheme.color.warehouseBackgroundColor,
              ),
            ),
          ),
          SizedBox(height: isLargeScreen ? 26 : 16),
          googleInterText(
            _product!.name,
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.white,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              _product!.type,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsCard() {
    return Card(
      margin: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            googleInterText(
              'Product Details',
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
            const SizedBox(height: 16),
            _buildDetailRow('Product Code', _product!.code, Icons.qr_code),
            const Divider(height: 24),
            _buildDetailRow(
              'Description',
              _product!.description,
              Icons.description,
            ),
            const Divider(height: 24),
            _buildDetailRow(
              'Company Name',
              _product!.companyName,
              Icons.apartment_sharp,
            ),
            if (_product!.shelfCode != null &&
                _product!.shelfCode!.isNotEmpty) ...[
              const Divider(height: 24),
              _buildDetailRow(
                'Shelf Location',
                _product!.shelfCode!,
                Icons.location_on,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _purchasePrice(double purchaseCost) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            googleInterText(
              'Purchase Information',
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.currency_rupee,
                      size: 20,
                      color: Colors.grey.shade600,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Purchase (Per Unit)',
                      style: TextStyle(
                        fontSize: 15,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ],
                ),
                googleInterText(
                  '₹${_product!.purchaseCost.toStringAsFixed(2)}',
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPricingCard() {
    final bool includesGst = _product!.isPriceIncludingGst;

    final double basePrice = includesGst
        ? (_product!.totalGst > 0
              ? _product!.price / (1 + _product!.totalGst / 100)
              : _product!.price)
        : _product!.price;

    final double finalPrice = includesGst
        ? _product!.price
        : _product!.price + (_product!.price * _product!.totalGst / 100);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            googleInterText(
              'Pricing Information',
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
            const SizedBox(height: 16),

            // Base Price with icon (UI reference style)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.currency_rupee,
                      size: 20,
                      color: Colors.grey.shade600,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Base Price',
                      style: TextStyle(
                        fontSize: 15,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ],
                ),
                googleInterText(
                  '₹${basePrice.toStringAsFixed(2)}',
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ],
            ),

            // GST Breakdown (conditional)
            if (_product!.totalGst > 0) ...[
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'CGST (${_product!.cgst.toStringAsFixed(1)}%)',
                    style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                  ),
                  Text(
                    '₹${(basePrice * _product!.cgst / 100).toStringAsFixed(2)}',
                    style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'SGST (${_product!.sgst.toStringAsFixed(1)}%)',
                    style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                  ),
                  Text(
                    '₹${(basePrice * _product!.sgst / 100).toStringAsFixed(2)}',
                    style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
                  ),
                ],
              ),
              const Divider(height: 24),
            ],

            // Final Price with highlighted container (UI reference style)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: ColorTheme.color.warehouseBackgroundColor.withOpacity(
                  0.1,
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  googleInterText(
                    includesGst
                        ? 'Sale Price (Incl. GST)'
                        : 'Final Price (Incl. GST)',
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                  googleInterText(
                    '₹${finalPrice.toStringAsFixed(2)}',
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: ColorTheme.color.warehouseBackgroundColor,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStockCard(bool isLowStock, String formattedWeight) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            googleInterText(
              'Stock Information',
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isLowStock ? Colors.red.shade50 : Colors.green.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isLowStock
                      ? Colors.red.shade200
                      : Colors.green.shade200,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.inventory_2,
                    size: 40,
                    color: isLowStock
                        ? Colors.red.shade700
                        : Colors.green.shade700,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isLowStock ? 'Low Stock Alert' : 'In Stock',
                          style: TextStyle(
                            fontSize: 12,
                            color: isLowStock
                                ? Colors.red.shade700
                                : Colors.green.shade700,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Visibility(
                          visible: _product!.unit == 'pieces',
                          child: googleInterText(
                            '${_product!.stock.toStringAsFixed(_product!.stock % 1 == 0 ? 0 : 2)} pieces',
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: isLowStock
                                ? Colors.red.shade900
                                : Colors.green.shade900,
                          ),
                        ),
                        Visibility(
                          visible:
                              _product!.unit == 'kg' ||
                              _product!.unit == 'g' ||
                              _product!.unit == 'mg',
                          child: googleInterText(
                            formattedWeight,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: isLowStock
                                ? Colors.red.shade900
                                : Colors.green.shade900,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStockTotalAmountCard() {
    final bool includesGst = _product!.isPriceIncludingGst;

    // Unit prices
    final double baseUnit = includesGst
        ? (_product!.totalGst > 0
              ? _product!.price / (1 + _product!.totalGst / 100)
              : _product!.price)
        : _product!.price;

    final double finalUnit = includesGst
        ? _product!.price
        : _product!.price + (_product!.price * _product!.totalGst / 100);

    // Totals for stock
    final double totalBase = baseUnit * currentStock;
    final double totalFinal = finalUnit * currentStock;

    final double totalCgst = totalBase * (_product!.cgst / 100);
    final double totalSgst = totalBase * (_product!.sgst / 100);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            googleInterText(
              'Total Stock Cost',
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
            const SizedBox(height: 16),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Total (Excl. GST)'),
                googleInterText(
                  '₹${totalBase.toStringAsFixed(2)}',
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ],
            ),

            if (_product!.totalGst > 0) ...[
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Total CGST (${_product!.cgst}%)'),
                  Text('₹${totalCgst.toStringAsFixed(2)}'),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Total SGST (${_product!.sgst}%)'),
                  Text('₹${totalSgst.toStringAsFixed(2)}'),
                ],
              ),
            ],

            const Divider(height: 24),

            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: ColorTheme.color.warehouseBackgroundColor.withOpacity(
                  0.1,
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  googleInterText(
                    'Total (Incl. GST)',
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                  googleInterText(
                    '₹${totalFinal.toStringAsFixed(2)}',
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: ColorTheme.color.warehouseBackgroundColor,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAdditionalInfoCard() {
    return Card(
      margin: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            googleInterText(
              'Additional Information',
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
            const SizedBox(height: 16),
            _buildInfoChip('Product ID', _product!.id, Icons.fingerprint),
            const SizedBox(height: 12),
            _buildInfoChip('Unit Type', _product!.unit, Icons.straighten),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.only(bottom: 8.0), // adjust as needed
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: Icon(Icons.qr_code_2, size: 24),
                  label: googleInterText(
                    'Generate Barcode',
                    fontSize: 17,
                    color: Colors.white,
                  ),
                  style: ElevatedButton.styleFrom(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    backgroundColor: ColorTheme.color.warehouseBackgroundColor,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: _showBarcodeDialog,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, IconData icon) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: Colors.grey.shade600),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              googleInterText(value, fontSize: 15, fontWeight: FontWeight.w500),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInfoChip(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.grey.shade700),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showDeleteConfirmation() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: googleInterText('Delete Product?'),
        content: Text(
          'Are you sure you want to delete "${_product!.name}"? This action cannot be undone.',
        ),
        actions: [
          Row(
            children: [
              Expanded(
                child: AppTextButton(
                  buttonText: 'Cancel',
                  onPressed: () => Navigator.pop(context),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AppTextButton(
                  onPressed: () async {
                    // Close the dialog first
                    Navigator.pop(context);

                    // Now safely delete
                    await _deleteProduct();
                  },

                  gradientColors: [
                    ColorTheme.color.deleteColor,
                    ColorTheme.color.deleteColorDark,
                  ],
                  buttonText: 'Delete',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  late ProductControllersApi _productControllersApi;

  Future<void> _deleteProduct() async {
    try {
      await _productControllersApi.deleteProduct(
        context: context,
        productId: _product!.id,
        webUri: webUri,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Product deleted successfully'),
          backgroundColor: Colors.green,
        ),
      );

      // Go back to product list
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to delete product'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
