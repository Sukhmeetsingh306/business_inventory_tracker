import 'package:business_inventory_app/api/model/login_model_api.dart';
import 'package:business_inventory_app/screens/product/add_new_product.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../api/controllers/product_controllers_api.dart';
import '../../api/model/product_model_api.dart';
import '../../utils/fonts/google_fonts_utils.dart';
import '../../utils/theme/color/color_theme.dart';

class ProductScreen extends StatefulWidget {
  final LoginModelApi user;

  const ProductScreen({super.key, required this.user});

  static String routeName(String companyName) => '/$companyName/product';
  static String routePath(String companyName) => '/$companyName/product';

  @override
  State<ProductScreen> createState() => _ProductScreenState();
}

class _ProductScreenState extends State<ProductScreen> {
  late LoginModelApi _user;

  final ProductControllersApi _productControllerApi = ProductControllersApi();
  List<ProductModelApi> _products = [];

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _user = widget.user;
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    setState(() => _isLoading = true);
    final products = await _productControllerApi.fetchProducts(context);
    setState(() {
      _products = products;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: AppBar(
        backgroundColor: ColorTheme.color.warehouseBackgroundColor,
        title: googleInterText(
          "Products",
          color: ColorTheme.color.textWhiteColor,
          fontWeight: FontWeight.w700,
          fontSize: 24,
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 6,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.add, color: Colors.white),
            tooltip: 'Add Product',
            onPressed: () {
              if (kIsWeb) {
                context.go(AddNewProduct.routeName(_user.companyName));
              } else {
                context.push(AddNewProduct.routeName(_user.companyName));
              }
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _products.isEmpty
          ? const Center(child: Text('No products found'))
          : RefreshIndicator(
              onRefresh: _loadProducts,
              child: ListView.builder(
                itemCount: _products.length,
                itemBuilder: (context, index) {
                  final product = _products[index];
                  return Card(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: ListTile(
                      title: Text(product.name),
                      subtitle: Text('${product.type} | ${product.code}'),
                      trailing: Text('₹${product.price.toStringAsFixed(2)}'),
                    ),
                  );
                },
              ),
            ),
    );
  }
}
