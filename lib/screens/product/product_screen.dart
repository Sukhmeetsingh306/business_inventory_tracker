import 'dart:convert';

import 'package:business_inventory_app/api/model/login_model_api.dart';
import 'package:business_inventory_app/screens/product/add_new_product.dart';
import 'package:business_inventory_app/screens/product/product_detail_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../api/controllers/product_controllers_api.dart';
import '../../api/model/product_model_api.dart';
import '../../utils/code/text_code.dart';
import '../../utils/fonts/google_fonts_utils.dart';
import '../../utils/theme/color/color_theme.dart';
import '../session/user_session.dart';

enum ProductFilter { all, stockPieces, stockKg, outOfStock }

class ProductScreen extends StatefulWidget {
  final LoginModelApi user;
  final ProductFilter initialFilter;

  const ProductScreen({
    super.key,
    required this.user,
    required this.initialFilter,
  });

  static String routePath(String companyName) => '/$companyName/product';

  @override
  State<ProductScreen> createState() => _ProductScreenState();
}

class _ProductScreenState extends State<ProductScreen> {
  LoginModelApi? _user;

  final ProductControllersApi _productControllerApi = ProductControllersApi();
  final TextEditingController _searchController = TextEditingController();
  List<ProductModelApi> _products = [];
  List<ProductModelApi> _filteredProducts = [];

  bool _isLoading = false;
  bool _showSearchBar = false;

  String? _errorMessage;
  String _selectedFilter = 'None';

  late final ProductFilter _dashboardFilter;

  @override
  void initState() {
    super.initState();
    _user = widget.user;
    _filteredProducts = List.from(_products);

    _dashboardFilter = widget.initialFilter;
    _loadUserAndProducts();
  }

  Future<void> _loadUserAndProducts() async {
    // Get user from session
    _user = UserSession.instance.value;
    _loadProducts();
  }

  void _applyInitialFilter() {
    switch (_dashboardFilter) {
      case ProductFilter.all:
        _filteredProducts = _products;
        _selectedFilter = "All";
        break;

      case ProductFilter.stockPieces:
        _filteredProducts = _products
            .where((p) => p.unit == 'pieces' && p.stock > 0)
            .toList();
        _selectedFilter = "Stock (Pieces)";
        break;

      case ProductFilter.stockKg:
        _filteredProducts = _products
            .where((p) => ["kg", "g", "mg"].contains(p.unit) && p.stock > 0)
            .toList();
        _selectedFilter = "Stock (Kg)";
        break;

      case ProductFilter.outOfStock:
        _filteredProducts = _products.where((p) => p.stock <= 0).toList();
        _selectedFilter = "Out of Stock";
        break;
    }
  }

  Future<void> _loadProducts() async {
    if (_user == null) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // debugPrint('🔄 Loading products...');
      final products = await _productControllerApi.fetchProducts(context);
      // debugPrint('   Loaded ${products.length} products');

      if (mounted) {
        setState(() {
          _products = products;
          _filteredProducts = products;
          _isLoading = false;
          _applyInitialFilter();
        });
      }
    } catch (e) {
      // debugPrint('❌ Error loading products: $e');
      setState(() {
        _isLoading = false;
      });

      if (e.toString().contains('SESSION_EXPIRED')) {
        return;
      }

      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  void _filterProducts(String query) {
    final searchLower = query.toLowerCase();
    setState(() {
      if (query.isEmpty) {
        _filteredProducts = _products;
      } else {
        _filteredProducts = _products.where((product) {
          return product.name.toLowerCase().contains(searchLower) ||
              product.code.toLowerCase().contains(searchLower) ||
              product.type.toLowerCase().contains(searchLower);
        }).toList();
      }
    });
  }

  void _showFilterSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header Row with Clear button
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  googleInterText(
                    "Filter Products",
                    color: ColorTheme.color.warehouseBackgroundColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 25,
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _filteredProducts = List.from(_products);
                        _selectedFilter = "None";
                      });
                      Navigator.pop(context);
                    },
                    child: googleInterText(
                      "Clear Filter",
                      color: ColorTheme.color.lustRedColor,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),
              const Divider(height: 1, thickness: 1),

              // Filter options separated by dividers
              _buildFilterOption("Pieces Only", "Pieces", () {
                setState(() {
                  _filteredProducts = _products
                      .where((p) => p.unit == "pieces")
                      .toList();
                  _selectedFilter = "Pieces";
                });
              }),
              const Divider(height: 1),
              _buildFilterOption("Weight Items (kg / g / mg)", "Weight", () {
                setState(() {
                  _filteredProducts = _products
                      .where((p) => ["kg", "g", "mg"].contains(p.unit))
                      .toList();
                  _selectedFilter = "Weight";
                });
              }),
              const Divider(height: 1),
              _buildFilterOption("A → Z (Alphabetical)", "A-Z", () {
                setState(() {
                  _filteredProducts.sort(
                    (a, b) =>
                        a.name.toLowerCase().compareTo(b.name.toLowerCase()),
                  );
                  _selectedFilter = "A-Z";
                });
              }),
              const Divider(height: 1),
              _buildFilterOption("Z → A (Alphabetical)", "Z-A", () {
                setState(() {
                  _filteredProducts.sort(
                    (a, b) =>
                        b.name.toLowerCase().compareTo(a.name.toLowerCase()),
                  );
                  _selectedFilter = "Z-A";
                });
              }),
              const Divider(height: 1),
              _buildFilterOption("Newest", "Newest", () {
                setState(() {
                  _filteredProducts.sort(
                    (a, b) => (b.createdAt ?? DateTime(1970)).compareTo(
                      a.createdAt ?? DateTime(1970),
                    ),
                  );
                  _selectedFilter = "Newest";
                });
              }),
              const Divider(height: 1),
              _buildFilterOption("Oldest", "Oldest", () {
                setState(() {
                  _filteredProducts.sort(
                    (a, b) => (a.createdAt ?? DateTime(1970)).compareTo(
                      b.createdAt ?? DateTime(1970),
                    ),
                  );
                  _selectedFilter = "Oldest";
                });
              }),
            ],
          ),
        );
      },
    );
  }

  int get totalProducts => _products.length;

  int get lowStockCount {
    return _products.where((p) {
      if (p.stock <= 0) return false;
      if (p.unit == 'pieces') return p.stock < 10;
      return p.stock < 2; // kg threshold
    }).length;
  }

  int get outOfStockCount => _products.where((p) => p.stock <= 0).length;

  int get inStockCount => _products.where((p) => p.stock > 0).length;

  int get piecesCount => _products
      .where((p) => p.unit == 'pieces')
      .fold(0, (sum, p) => sum + p.stock.round());

  double get weightInKg {
    double total = 0;
    for (var p in _products) {
      if (p.unit == 'kg') total += p.stock;
      if (p.unit == 'g') total += p.stock / 1000;
      if (p.unit == 'mg') total += p.stock / 1000000;
    }
    return total;
  }

  Widget _buildLeftSummaryPanel() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          googleInterText(
            'Inventory Overview',
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: ColorTheme.color.warehouseBackgroundColor,
          ),
          const SizedBox(height: 20),

          GestureDetector(
            onTap: () {
              setState(() {
                _filteredProducts = _products;
                _selectedFilter = "All";
              });
            },
            child: summaryCard(
              title: 'Total Products',
              value: totalProducts.toString(),
              icon: Icons.inventory_2_outlined,
              color: Colors.blue,
            ),
          ),

          GestureDetector(
            onTap: () {
              setState(() {
                _filteredProducts = _products
                    .where((p) => p.stock > 0)
                    .toList();
                _selectedFilter = "In Stock";
              });
            },
            child: summaryCard(
              title: 'In Stock',
              value: inStockCount.toString(),
              icon: Icons.check_circle_outline,
              color: Colors.green,
            ),
          ),
          GestureDetector(
            onTap: () {
              setState(() {
                _filteredProducts = _products
                    .where(
                      (p) =>
                          (p.stock > 0 &&
                          (p.unit == 'pieces' ? p.stock < 10 : p.stock < 2)),
                    )
                    .toList();
                _selectedFilter = "Low Stock";
              });
            },
            child: summaryCard(
              title: 'Low Stock',
              value: lowStockCount.toString(),
              icon: Icons.warning_amber_rounded,
              color: Colors.orange,
            ),
          ),
          GestureDetector(
            onTap: () {
              setState(() {
                _filteredProducts = _products
                    .where((p) => p.stock <= 0)
                    .toList();
                _selectedFilter = "Out of Stock";
              });
            },
            child: summaryCard(
              title: 'Out of Stock',
              value: outOfStockCount.toString(),
              icon: Icons.error_outline,
              color: Colors.redAccent,
            ),
          ),

          const SizedBox(height: 12),
          const Divider(),

          GestureDetector(
            onTap: () {
              setState(() {
                _filteredProducts = _products
                    .where((p) => p.unit == 'pieces')
                    .toList();
                _selectedFilter = "Pieces";
              });
            },
            child: summaryCard(
              title: 'Pieces Available',
              value: piecesCount.toString(),
              icon: Icons.format_list_numbered,
              color: Colors.teal,
              textColor: Colors.black,
            ),
          ),
          GestureDetector(
            onTap: () {
              setState(() {
                _filteredProducts = _products
                    .where((p) => ["kg", "g", "mg"].contains(p.unit))
                    .toList();
                _selectedFilter = "Weight";
              });
            },
            child: summaryCard(
              title: 'Weight Available (kg)',
              value: weightInKg.toStringAsFixed(2),
              icon: Icons.scale_outlined,
              color: Colors.purple,
              textColor: Colors.black,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterOption(String title, String value, VoidCallback onTap) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: googleInterTextLato(
        title,
        fontWeight: FontWeight.w500,
        fontSize: 16,
      ),
      trailing: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        transitionBuilder: (child, animation) =>
            ScaleTransition(scale: animation, child: child),
        child: _selectedFilter == value
            ? Icon(
                Icons.check,
                color: Colors.green.shade600,
                size: 22,
                key: ValueKey(value),
              )
            : const SizedBox.shrink(key: ValueKey("empty")),
      ),
      onTap: () {
        onTap();
        Navigator.pop(context);
      },
    );
  }

  Widget _buildTopBar() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      color: Colors.white,
      child: Row(
        children: [
          Expanded(
            child: googleInterText(
              '${_filteredProducts.length} Products Found',
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.filter_list, color: Colors.black87),
            onPressed: _showFilterSheet, // Assuming you have this method
          ),
          IconButton(
            icon: Icon(
              _showSearchBar ? Icons.search_off : Icons.search,
              color: _showSearchBar
                  ? ColorTheme.color.warehouseBackgroundColor
                  : Colors.black87,
            ),
            onPressed: () {
              setState(() => _showSearchBar = !_showSearchBar);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildMainContent(bool isLargeScreen) {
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
            icon: const Icon(Icons.refresh, color: Colors.white),
            tooltip: 'Refresh',
            onPressed: _loadProducts,
          ),
          IconButton(
            icon: const Icon(Icons.add, color: Colors.white),
            tooltip: 'Add Product',
            onPressed: () {
              if (kIsWeb) {
                context.go(AddNewProduct.routeName(_user!.companyName));
              } else {
                context
                    .push(AddNewProduct.routeName(_user!.companyName))
                    .then((_) => _loadProducts());
              }
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                _buildTopBar(),
                Expanded(
                  child: isLargeScreen
                      ? Row(
                          children: [
                            Expanded(flex: 3, child: _buildLeftSummaryPanel()),
                            Expanded(
                              flex: 7,
                              child: _buildBody(), // Call universal body
                            ),
                          ],
                        )
                      : _buildBody(), // Call universal body
                ),
              ],
            ),
      floatingActionButtonLocation: isLargeScreen
          ? FloatingActionButtonLocation.startFloat
          : FloatingActionButtonLocation.endFloat,

      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          if (kIsWeb) {
            context.go(AddNewProduct.routeName(_user!.companyName));
          } else {
            context
                .push(AddNewProduct.routeName(_user!.companyName))
                .then((_) => _loadProducts());
          }
        },
        backgroundColor: ColorTheme.color.warehouseBackgroundColor,
        icon: const Icon(Icons.add, color: Colors.white),
        label: googleInterText(
          'Add Product',
          fontSize: 16,
          color: Colors.white,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Determine screen size for responsiveness
    final isLargeScreen = MediaQuery.of(context).size.width > 900;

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
        return _buildMainContent(isLargeScreen);
      },
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            googleInterTextLato('Loading products...', fontSize: 18),
          ],
        ),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Colors.red.shade300),
            const SizedBox(height: 16),
            Text(
              'Error loading products',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.red.shade700,
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey),
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _loadProducts,
              icon: const Icon(Icons.refresh),
              label: googleInterText('Retry', fontSize: 16),
            ),
          ],
        ),
      );
    }

    if (_products.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.inventory_2_outlined,
              size: 80,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            googleInterText(
              'No products yet',
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade700,
            ),
            const SizedBox(height: 8),
            Text(
              'Add your first product to get started',
              style: TextStyle(color: Colors.grey.shade600),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                if (kIsWeb) {
                  context.go(AddNewProduct.routeName(_user!.companyName));
                } else {
                  context
                      .push(AddNewProduct.routeName(_user!.companyName))
                      .then((_) => _loadProducts());
                }
              },
              icon: const Icon(Icons.add),
              label: const Text('Add Product'),
              style: ElevatedButton.styleFrom(
                backgroundColor: ColorTheme.color.warehouseBackgroundColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        /// 🔥 UNIVERSAL ANIMATED SEARCH BAR
        AnimatedCrossFade(
          duration: const Duration(milliseconds: 300),
          crossFadeState: _showSearchBar
              ? CrossFadeState.showFirst
              : CrossFadeState.showSecond,
          firstChild: Container(
            padding: const EdgeInsets.all(12),
            color: Colors.white,
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: 'Search product by name, code, or type...',
                suffixIcon: IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    _searchController.clear();
                    _filterProducts('');
                    setState(() => _showSearchBar = false);
                  },
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onChanged: _filterProducts,
            ),
          ),
          secondChild: const SizedBox(
            width: double.infinity,
          ), // Maintains width during animation
        ),

        /// 🔥 LIST
        Expanded(
          child: RefreshIndicator(
            onRefresh: _loadProducts,
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _filteredProducts.length,
              itemBuilder: (context, index) {
                return _buildProductCard(_filteredProducts[index]);
              },
            ),
          ),
        ),
      ],
    );
  }

  String formatStock(ProductModelApi product) {
    if (product.unit == 'pieces') {
      return '${product.stock.toStringAsFixed(product.stock % 1 == 0 ? 0 : 2)} pieces';
    }

    // weight (stored in kg)
    double stockInKg = product.stock;

    int kgPart = stockInKg.floor();
    double decimalPart = stockInKg - kgPart;
    int gPart = (decimalPart * 1000).floor();
    int mgPart = ((stockInKg - kgPart - gPart / 1000) * 1000000).round();

    final parts = <String>[];
    if (kgPart > 0) parts.add('$kgPart kg');
    if (gPart > 0) parts.add('$gPart g');
    if (mgPart > 0) parts.add('$mgPart mg');

    return parts.isEmpty ? '0 kg' : parts.join(' ');
  }

  Widget _buildProductCard(ProductModelApi product) {
    bool isOutOfStock = false;
    bool isLowStock = false;

    final unit = product.unit.toLowerCase();
    final stock = product.stock;

    // 🔴 Highest priority: OUT OF STOCK
    if (stock <= 0) {
      isOutOfStock = true;
    } else {
      if (unit == 'pieces') {
        // 🔵 Low stock for pieces: 1–10
        isLowStock = stock > 0 && stock <= 10;
      } else {
        // Convert everything to KG
        double stockInKg = stock;

        if (unit == 'g') {
          stockInKg = stock / 1000;
        } else if (unit == 'mg') {
          stockInKg = stock / 1000000;
        }

        // 🔵 Low stock for weight: >0 and <2kg
        isLowStock = stockInKg > 0 && stockInKg < 2;
      }
    }

    // 🎨 Decide color
    Color stockColor;
    if (isOutOfStock) {
      stockColor = Colors.red;
    } else if (isLowStock) {
      stockColor = const Color.fromARGB(255, 255, 175, 3);
    } else {
      stockColor = Colors.green;
    }

    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: () {
          //debugPrint('Navigating to product detail: ${product.name}');
          final data = {'user': _user!, 'product': product};

          if (kIsWeb) {
            context.go(
              ProductDetailScreen.routeName(_user!.companyName, product.id),
              extra: {
                'user': jsonEncode(_user!.toJson()),
                'product': jsonEncode(product.toJson()),
              },
            );
          } else {
            context
                .push(
                  ProductDetailScreen.routeName(_user!.companyName, product.id),
                  extra: {'user': _user!, 'product': product},
                )
                .then((_) => _loadProducts());
          }
        },

        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header row with name and price
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Product initial avatar
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: ColorTheme.color.warehouseBackgroundColor
                          .withAlpha(32),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                      child: googleInterText(
                        product.name.isNotEmpty
                            ? product.name[0].toUpperCase()
                            : 'P',
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: ColorTheme.color.warehouseBackgroundColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Product name and type
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        googleInterText(
                          product.name,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.blue.shade50,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                product.type,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.blue.shade700,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                product.code,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  // Price with GST
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      googleInterText(
                        '₹${product.priceWithGst.toStringAsFixed(2)}',
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: ColorTheme.color.warehouseBackgroundColor,
                      ),
                      if (product.totalGst > 0)
                        Text(
                          'incl. ${product.totalGst.toStringAsFixed(1)}% GST',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.grey.shade600,
                          ),
                        ),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Description
              Text(
                product.description,
                style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),

              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 12),

              // Bottom info row
              Row(
                children: [
                  // Stock
                  Expanded(
                    child: buildInfoChip(
                      icon: Icons.inventory_2_outlined,
                      label: 'Stock',
                      value: formatStock(product),
                      color: stockColor,
                    ),
                  ),

                  const SizedBox(width: 8),
                  // Base Price
                  Expanded(
                    child: buildInfoChip(
                      icon: Icons.currency_rupee,
                      label: 'Base',
                      value: '₹${product.price.toStringAsFixed(2)}',
                      color: Colors.orange,
                    ),
                  ),
                  if (product.shelfCode != null &&
                      product.shelfCode!.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    // Shelf code
                    Expanded(
                      child: buildInfoChip(
                        icon: Icons.location_on_outlined,
                        label: 'Shelf',
                        value: product.shelfCode!,
                        color: Colors.purple,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
