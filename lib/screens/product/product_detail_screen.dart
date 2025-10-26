import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../api/model/login_model_api.dart';
import '../../api/model/product_model_api.dart';
import '../../utils/fonts/google_fonts_utils.dart';
import '../../utils/theme/color/color_theme.dart';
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
  late ProductModelApi _product;

  @override
  void initState() {
    super.initState();
    _product = widget.product;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: AppBar(
        backgroundColor: ColorTheme.color.warehouseBackgroundColor,
        title: googleInterText(
          _product.name,
          color: ColorTheme.color.textWhiteColor,
          fontWeight: FontWeight.w700,
          fontSize: 20,
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 6,
        centerTitle: true,
        actions: [
          // In product_detail_screen.dart, update the edit button:
          IconButton(
            icon: const Icon(Icons.edit, color: Colors.white),
            tooltip: 'Edit Product',
            onPressed: () async {
              final result = await context.push(
                EditProductScreen.routeName(
                  widget.user.companyName,
                  _product.id,
                ),
                extra: {'user': widget.user, 'product': _product},
              );

              // Refresh if updated
              if (result == true && mounted) {
                Navigator.pop(context, true);
              }
            },
          ),

          IconButton(
            icon: const Icon(Icons.delete, color: Colors.white),
            tooltip: 'Delete Product',
            onPressed: () {
              _showDeleteConfirmation();
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Hero section with product initial
            _buildHeroSection(),

            // Product details
            _buildDetailsCard(),

            // Pricing section
            _buildPricingCard(),

            // Stock section
            _buildStockCard(),

            // Additional info
            _buildAdditionalInfoCard(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroSection() {
    return Container(
      width: double.infinity,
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
          // Product initial avatar
          Container(
            width: 100,
            height: 100,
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
                _product.name.isNotEmpty ? _product.name[0].toUpperCase() : 'P',
                fontSize: 48,
                fontWeight: FontWeight.bold,
                color: ColorTheme.color.warehouseBackgroundColor,
              ),
            ),
          ),
          const SizedBox(height: 16),
          googleInterText(
            _product.name,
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
              _product.type,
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
            _buildDetailRow('Product Code', _product.code, Icons.qr_code),
            const Divider(height: 24),
            _buildDetailRow(
              'Description',
              _product.description,
              Icons.description,
            ),
            if (_product.shelfCode != null &&
                _product.shelfCode!.isNotEmpty) ...[
              const Divider(height: 24),
              _buildDetailRow(
                'Shelf Location',
                _product.shelfCode!,
                Icons.location_on,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPricingCard() {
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

            // Base Price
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
                  '₹${_product.price.toStringAsFixed(2)}',
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ],
            ),

            const SizedBox(height: 12),

            // GST Breakdown
            if (_product.totalGst > 0) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'CGST (${_product.cgst.toStringAsFixed(1)}%)',
                    style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                  ),
                  Text(
                    '₹${(_product.price * _product.cgst / 100).toStringAsFixed(2)}',
                    style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'SGST (${_product.sgst.toStringAsFixed(1)}%)',
                    style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                  ),
                  Text(
                    '₹${(_product.price * _product.sgst / 100).toStringAsFixed(2)}',
                    style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
                  ),
                ],
              ),
              const Divider(height: 24),
            ],

            // Final Price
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
                    'Final Price (incl. GST)',
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                  googleInterText(
                    '₹${_product.priceWithGst.toStringAsFixed(2)}',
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

  Widget _buildStockCard() {
    final bool isLowStock = _product.stock < 10;

    // Helper to convert total stock in kg to kg, g, mg parts
    int kgPart = 0, gPart = 0, mgPart = 0;
    String formattedWeight = '';

    if (_product.unit == 'kg' ||
        _product.unit == 'g' ||
        _product.unit == 'mg') {
      double stockInKg = _product.stock;

      // Convert based on unit
      if (_product.unit == 'g') {
        stockInKg = _product.stock / 1000;
      } else if (_product.unit == 'mg') {
        stockInKg = _product.stock / 1000000;
      }
      kgPart = stockInKg.floor();
      double decimalPart = stockInKg - kgPart;
      gPart = (decimalPart * 1000).floor();
      mgPart = ((stockInKg - kgPart - gPart / 1000) * 1000000).round();

      // Build display string skipping zero parts
      List<String> parts = [];
      if (kgPart > 0) {
        parts.add('$kgPart kg');
      }
      if (gPart > 0) {
        parts.add('$gPart g');
      }
      if (mgPart > 0) {
        parts.add('$mgPart mg');
      }
      if (parts.isEmpty) {
        parts.add('0 kg');
      }
      formattedWeight = parts.join(' ');
    }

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
                          visible: _product.unit == 'pieces',
                          child: googleInterText(
                            '${_product.stock.toStringAsFixed(_product.stock % 1 == 0 ? 0 : 2)} pieces',
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: isLowStock
                                ? Colors.red.shade900
                                : Colors.green.shade900,
                          ),
                        ),
                        Visibility(
                          visible:
                              _product.unit == 'kg' ||
                              _product.unit == 'g' ||
                              _product.unit == 'mg',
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
            _buildInfoChip('Product ID', _product.id, Icons.fingerprint),
            const SizedBox(height: 12),
            _buildInfoChip('Unit Type', _product.unit, Icons.straighten),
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
        title: googleInterText('Delete Product?'),
        content: Text(
          'Are you sure you want to delete "${_product.name}"? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              // TODO: Implement delete functionality
              debugPrint('Delete product: ${_product.id}');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
