import 'package:business_inventory_app/screens/card/user_setting_screen.dart';
import 'package:business_inventory_app/screens/customer/customer_list_screen.dart';
import 'package:business_inventory_app/screens/sales/sale_dashboard_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../api/controllers/product_controllers_api.dart';
import '../api/model/login_model_api.dart';
import '../api/model/product_model_api.dart';
import '../utils/code/screen/skeleton_screen.dart';
import '../utils/fonts/google_fonts_utils.dart';
import '../utils/space_widget_utils.dart';
import '../utils/theme/color/color_theme.dart';
import 'inventory/inventory_value_screen.dart';
import 'product/product_screen.dart';
import 'sales/add_new_sale.dart';
import 'session/user_session.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  static const String routeName = '/dashboard';
  static String routePath = '/dashboard';

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  List<ProductModelApi> _products = [];
  LoginModelApi? _user;

  final ProductControllersApi _productControllerApi = ProductControllersApi();

  bool _isLoading = false;
  bool _isRefreshing = false;

  String? _errorMessage;

  // Computed getters
  double get totalInventoryValueWithGst => _products.fold(
    0.0,
    (sum, product) => sum + (product.stock * product.priceWithGst),
  );

  int get totalProductCount => _products.length;

  int get availableItemsCount =>
      _products.fold(0, (sum, p) => sum + (p.stock > 0 ? p.stock.round() : 0));

  /// Total items counted in 'pieces' unit
  int get availableItemsInPieces => _products
      .where((p) => p.unit == 'pieces' && p.stock > 0)
      .fold(0, (sum, p) => sum + p.stock.round());

  /// Total weight in kilograms for products in weight units
  double get availableItemsInWeightKg {
    double totalKg = 0.0;
    for (var p in _products) {
      if (p.stock > 0) {
        switch (p.unit) {
          case 'kg':
            totalKg += p.stock;
            break;
          case 'g':
            totalKg += p.stock / 1000;
            break;
          case 'mg':
            totalKg += p.stock / 1000000;
            break;
        }
      }
    }
    return totalKg;
  }

  int get outOfStockCount => _products.where((p) => p.stock <= 0).length;

  @override
  void initState() {
    super.initState();
    _loadUserAndProducts();
  }

  Future<void> _loadUserAndProducts() async {
    // Get user from session
    _user = UserSession.instance.value;
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    if (_user == null || _products.isNotEmpty) return;

    setState(() {
      if (_products.isEmpty) {
        _isLoading = true;
      } else {
        _isRefreshing = true;
      }
      _errorMessage = null;
    });

    try {
      final products = await _productControllerApi.fetchProducts(context);

      if (!mounted) return;

      setState(() {
        _products = products;
        _isLoading = false;
        _isRefreshing = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _isRefreshing = false;
      });

      if (e.toString().contains('SESSION_EXPIRED')) {
        return;
      }

      setState(() {
        _errorMessage = e.toString();
      });
    }
  }

  void _showComingSoonDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return LayoutBuilder(
          builder: (context, constraints) {
            // Match your existing 900px large screen cutoff breakpoint
            final isLargeScreen = constraints.maxWidth > 900;

            return Dialog(
              backgroundColor: Colors.white,
              surfaceTintColor: Colors.transparent,
              elevation: isLargeScreen ? 12 : 6,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(isLargeScreen ? 28 : 24),
              ),
              child: Container(
                // Max width ensures it looks locked-in on desktop/web views
                constraints: BoxConstraints(
                  maxWidth: isLargeScreen ? 460 : 380,
                ),
                padding: EdgeInsets.symmetric(
                  horizontal: isLargeScreen ? 32 : 20,
                  vertical: isLargeScreen ? 36 : 24,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Dynamic Size Illustration Circle
                    Container(
                      width: isLargeScreen ? 80 : 64,
                      height: isLargeScreen ? 80 : 64,
                      decoration: BoxDecoration(
                        color: Colors.orange.withOpacity(0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.construction_rounded,
                        color: Colors.orange.shade800,
                        size: isLargeScreen ? 38 : 30,
                      ),
                    ),
                    SizedBox(height: isLargeScreen ? 24 : 16),

                    // Header Text
                    Text(
                      'Employees Coming Soon',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: isLargeScreen ? 22 : 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey.shade900,
                        letterSpacing: -0.2,
                      ),
                    ),
                    SizedBox(height: isLargeScreen ? 14 : 10),

                    // Description Body
                    Text(
                      'We are currently developing this feature to give you a better and smoother experience. It will be available in a future update.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: isLargeScreen ? 15 : 14,
                        height: 1.6,
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    SizedBox(height: isLargeScreen ? 32 : 24),

                    // Action Button
                    SizedBox(
                      width: double.infinity,
                      height: isLargeScreen ? 52 : 48,
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green.shade600,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          'Got it',
                          style: TextStyle(
                            fontSize: isLargeScreen ? 16 : 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<LoginModelApi?>(
      valueListenable: UserSession.instance,
      builder: (context, user, _) {
        if (user == null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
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

  Center _buildErrorView() {
    final isSessionExpired =
        _errorMessage?.contains("Session expired") ?? false;

    final Color accentColor = isSessionExpired
        ? Colors.orange.shade700
        : Colors.red.shade700;

    final IconData iconData = isSessionExpired
        ? Icons.lock_outline_rounded
        : Icons.error_outline_rounded;

    final String title = isSessionExpired
        ? 'Session Expired'
        : 'Unable to load data';

    final String subtitle = isSessionExpired
        ? 'Your session has expired. Please login again to continue accessing the dashboard.'
        : (_errorMessage?.isNotEmpty == true
              ? _errorMessage!
              : 'Something went wrong while loading the data. Please try again.');

    final String buttonText = isSessionExpired ? 'Login Again' : 'Retry';

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: accentColor.withAlpha(26)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(10),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 74,
                  height: 74,
                  decoration: BoxDecoration(
                    color: accentColor.withAlpha(26),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Icon(iconData, size: 36, color: accentColor),
                ),

                const SizedBox(height: 20),

                googleInterText(
                  title,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 10),

                googleInterText(
                  subtitle,
                  fontSize: 14,
                  color: Colors.grey.shade600,
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 24),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      if (isSessionExpired) {
                        context.go('/login-user');
                      } else {
                        _loadProducts();
                      }
                    },
                    icon: Icon(
                      isSessionExpired
                          ? Icons.login_rounded
                          : Icons.refresh_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                    label: googleInterText(
                      buttonText,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accentColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),

                if (!isSessionExpired) ...[
                  const SizedBox(height: 12),
                  googleInterText(
                    'Check your connection or try again in a moment.',
                    fontSize: 12,
                    color: Colors.grey.shade500,
                    textAlign: TextAlign.center,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget totalValueCard() {
    return Column(
      children: [
        googleInterText(
          _user!.companyName,
          fontWeight: FontWeight.w700,
          fontSize: 25,
          color: Colors.black87,
          letterSpacing: 1.2,
        ),
        const SizedBox(height: 20),
        GestureDetector(
          onTap: () {
            if (kIsWeb) {
              context.go(
                InventoryValueScreen.routeName(_user!.companyName),
                extra: {'user': _user, 'products': _products},
              );
            } else {
              context.push(
                InventoryValueScreen.routeName(_user!.companyName),
                extra: {'user': _user, 'products': _products},
              );
            }
          },
          child: TotalValueCard(
            totalValue: '₹${totalInventoryValueWithGst.toStringAsFixed(2)}',
          ),
        ),
      ],
    );
  }

  Widget navigationCards() {
    return Card(
      color: const Color.fromARGB(231, 255, 255, 255),
      elevation: 5,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                SizedBox(width: 4),
                googleReadexProText('Manage', fontSize: 28),
              ],
            ),
            const Divider(thickness: 2),
            const SizedBox(height: 10),
            _manage(
              'Products',
              icon: Image.asset(
                'assets/icon/box.png',
                scale: 19,
                color: Colors.redAccent,
              ),
              onTap: () {
                final filter = ProductFilter.all; // ✅ explicit

                if (kIsWeb) {
                  context.go(
                    ProductScreen.routePath(_user!.companyName),
                    extra: {'user': _user, 'filter': filter},
                  );
                } else {
                  context
                      .push(
                        ProductScreen.routePath(_user!.companyName),
                        extra: {'user': _user, 'filter': filter},
                      )
                      .then((_) {
                        _loadProducts();
                      });
                }
              },
            ),

            const Divider(thickness: 1.2),
            _manage(
              'Generate Bill',
              icon: Icon(
                Icons.receipt_long_rounded,
                color: const Color.fromARGB(221, 56, 103, 185),
              ),
              onTap: () {
                if (kIsWeb) {
                  context.go(
                    AddNewSale.routeName(_user!.companyName),
                    extra: _user,
                  );
                } else {
                  context
                      .push(
                        AddNewSale.routeName(_user!.companyName),
                        extra: _user,
                      )
                      .then((_) {
                        _loadProducts();
                      });
                }
              },
            ),
            const Divider(thickness: 1.2),
            _manage(
              'Sales Dashboard',
              icon: Icon(
                Icons.point_of_sale_outlined,
                color: Colors.purple.shade400,
              ),
              onTap: () {
                if (kIsWeb) {
                  context.go(
                    SalesDashboardScreen.routeName(_user!.companyName),
                    extra: _user,
                  );
                } else {
                  context
                      .push(
                        SalesDashboardScreen.routeName(_user!.companyName),
                        extra: _user,
                      )
                      .then((_) {
                        _loadProducts();
                      });
                }
              },
            ),
            const Divider(thickness: 1.2),
            _manage(
              'Customers',
              icon: const Icon(
                Icons.person_2_outlined,
                color: Colors.orangeAccent,
              ),
              onTap: () {
                if (kIsWeb) {
                  context.go(
                    CustomerListScreen.routeName(_user!.companyName),
                    extra: _user,
                  );
                } else {
                  context.push(
                    CustomerListScreen.routeName(_user!.companyName),
                    extra: _user,
                  );
                }
              },
            ),
            const Divider(thickness: 1.2),
            _manage(
              'Employees',
              icon: const Icon(Icons.group_outlined, color: Colors.green),
              onTap: () => _showComingSoonDialog(),
            ),
            const Divider(thickness: 1.2),
            _manage(
              'Settings',
              icon: Icon(Icons.settings, color: Colors.blueGrey.shade400),
              onTap: () {
                if (kIsWeb) {
                  context.go(
                    UserSettingsScreen.routeName(_user!.companyName),
                    extra: _user,
                  );
                } else {
                  context.push(
                    UserSettingsScreen.routeName(_user!.companyName),
                    extra: _user,
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _cardTotalProducts() => DataStatCard(
    title: 'Total Products',
    value: totalProductCount.toString(),
    icon: Icons.inventory_2_outlined,
    valueColor: Colors.blue,
    onTap: () {
      if (kIsWeb) {
        context.go(
          ProductScreen.routePath(_user!.companyName),
          extra: {'user': _user, 'filter': ProductFilter.all},
        );
      } else {
        context.push(
          ProductScreen.routePath(_user!.companyName),
          extra: {'user': _user, 'filter': ProductFilter.all},
        );
      }
    },
  );

  Widget _cardStockPieces() => DataStatCard(
    title: 'Stock (Pieces)',
    value: availableItemsInPieces.toString(),
    icon: Icons.format_list_numbered,
    valueColor: Colors.green,
    onTap: () {
      if (kIsWeb) {
        context.go(
          ProductScreen.routePath(_user!.companyName),
          extra: {'user': _user, 'filter': ProductFilter.stockPieces},
        );
      } else {
        context.push(
          ProductScreen.routePath(_user!.companyName),
          extra: {'user': _user, 'filter': ProductFilter.stockPieces},
        );
      }
    },
  );

  Widget _cardStockKg() => DataStatCard(
    title: 'Stock (Kg)',
    value: availableItemsInWeightKg.toStringAsFixed(2),
    icon: Icons.line_weight,
    valueColor: Colors.teal,
    onTap: () {
      if (kIsWeb) {
        context.go(
          ProductScreen.routePath(_user!.companyName),
          extra: {'user': _user, 'filter': ProductFilter.stockKg},
        );
      } else {
        context.push(
          ProductScreen.routePath(_user!.companyName),
          extra: {'user': _user, 'filter': ProductFilter.stockKg},
        );
      }
    },
  );

  Widget _cardOutOfStock() => DataStatCard(
    title: 'Out of Stock',
    value: outOfStockCount.toString(),
    icon: Icons.error_outline,
    valueColor: Colors.redAccent,
    onTap: () {
      if (kIsWeb) {
        context.go(
          ProductScreen.routePath(_user!.companyName),
          extra: {'user': _user, 'filter': ProductFilter.outOfStock},
        );
      } else {
        context.push(
          ProductScreen.routePath(_user!.companyName),
          extra: {'user': _user, 'filter': ProductFilter.outOfStock},
        );
      }
    },
  );

  Widget _buildMainBodyWeb(bool isLargeScreen, bool isLargeScreenWeb) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SizedBox(
          height: constraints.maxHeight.isFinite ? constraints.maxHeight : null,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 6,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    totalValueCard(),
                    const SizedBox(height: 30),

                    // your 3+1 / 2+2 logic here
                    _statsSection(),
                  ],
                ),
              ),

              Container(
                width: 2,
                margin: const EdgeInsets.symmetric(horizontal: 16),
                color: Colors.grey.shade400,
              ),

              Expanded(flex: 4, child: navigationCards()),
            ],
          ),
        );
      },
    );
  }

  Widget _statsSection() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isWide = constraints.maxWidth > 700;

        if (isWide) {
          return Column(
            children: [
              Row(
                children: [
                  Expanded(child: _cardTotalProducts()),
                  const SizedBox(width: 16),
                  Expanded(child: _cardStockPieces()),
                  const SizedBox(width: 16),
                  Expanded(child: _cardStockKg()),
                  const SizedBox(width: 16),
                  Expanded(child: _cardOutOfStock()),
                ],
              ),
            ],
          );
        } else {
          return Column(
            children: [
              Row(
                children: [
                  Expanded(child: _cardTotalProducts()),
                  const SizedBox(width: 16),
                  Expanded(child: _cardStockPieces()),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: _cardStockKg()),
                  const SizedBox(width: 16),
                  Expanded(child: _cardOutOfStock()),
                ],
              ),
            ],
          );
        }
      },
    );
  }

  List<_StatItem> get stats => [
    _StatItem(
      title: 'Total Products',
      value: totalProductCount.toString(),
      icon: Icons.inventory_2_outlined,
      color: Colors.blue,
      filter: ProductFilter.all,
    ),
    _StatItem(
      title: 'Stock (Pieces)',
      value: availableItemsInPieces.toString(),
      icon: Icons.format_list_numbered,
      color: Colors.green,
      filter: ProductFilter.stockPieces,
    ),
    _StatItem(
      title: 'Stock (Kg)',
      value: availableItemsInWeightKg.toStringAsFixed(2),
      icon: Icons.line_weight,
      color: Colors.teal,
      filter: ProductFilter.stockKg,
    ),
    _StatItem(
      title: 'Out of Stock',
      value: outOfStockCount.toString(),
      icon: Icons.error_outline,
      color: Colors.redAccent,
      filter: ProductFilter.outOfStock,
    ),
  ];

  Widget _buildSingleRowStats(List<_StatItem> stats) {
    return Row(
      children: stats.map((item) {
        return Padding(
          padding: const EdgeInsets.only(right: 6),
          child: SizedBox(width: 205, height: 110, child: dataStatsCard(item)),
        );
      }).toList(),
    );
  }

  DataStatCard dataStatsCard(_StatItem item) {
    return DataStatCard(
      title: item.title,
      value: item.value,
      icon: item.icon,
      valueColor: item.color,
      onTap: () {
        if (kIsWeb) {
          context.go(
            ProductScreen.routePath(_user!.companyName),
            extra: {'user': _user, 'filter': item.filter},
          );
        } else {
          context.push(
            ProductScreen.routePath(_user!.companyName),
            extra: {'user': _user, 'filter': item.filter},
          );
        }
      },
    );
  }

  Widget _buildTwoByTwoStats(List<_StatItem> stats) {
    return Column(
      children: [
        Row(
          children: stats.take(2).map((item) {
            return Padding(
              padding: const EdgeInsets.only(right: 6),
              child: SizedBox(
                width: 205,
                height: 110,
                child: dataStatsCard(item),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
        Row(
          children: stats.skip(2).take(2).map((item) {
            return Padding(
              padding: const EdgeInsets.only(right: 6),
              child: SizedBox(
                width: 205,
                height: 110,
                child: dataStatsCard(item),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildMainBodyMobile(bool isLargeScreen, bool isLargeScreenWeb) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double width = constraints.maxWidth;

        return Column(
          children: [
            totalValueCard(),
            const SizedBox(height: 30),

            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const ClampingScrollPhysics(),
              child: width < 600
                  ? _buildTwoByTwoStats(stats)
                  : _buildSingleRowStats(stats),
            ),

            sizedBoxH15(),
            navigationCards(),
          ],
        );
      },
    );
  }

  Widget _buildMainBody() {
    return Stack(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: LayoutBuilder(
            builder: (context, constraints) {
              bool isLargeScreen = constraints.maxWidth > 900;
              bool isLargeScreenWeb = constraints.maxWidth > 450;

              return isLargeScreen
                  ? SingleChildScrollView(
                      padding: EdgeInsets.only(
                        bottom: MediaQuery.of(context).viewInsets.bottom,
                      ),
                      child: Center(
                        // ✅ ADD THIS
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: constraints.maxWidth > 1900
                                ? 1850
                                : constraints.maxWidth > 1600
                                ? 1700
                                : 1500,
                          ),
                          child: Column(
                            children: [
                              _buildMainBodyWeb(
                                isLargeScreen,
                                isLargeScreenWeb,
                              ),
                              sizedBoxH20(),
                            ],
                          ),
                        ),
                      ),
                    )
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

        /// REFRESH OVERLAY
        if (_isRefreshing)
          Positioned.fill(
            child: Container(
              color: Colors.white,
              child: const SkeletonScreen(
                itemCount: 5,
                showHeader: true,
                showTopSummary: true,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildMainContent() {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: AppBar(
        backgroundColor: ColorTheme.color.warehouseBackgroundColor,
        title: googleInterText(
          "Dashboard",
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
            tooltip: 'Reload Data',
            onPressed: _loadProducts,
          ),
          // IconButton(
          //   icon: const Icon(Icons.logout, color: Colors.white),
          //   tooltip: 'Logout',
          //   onPressed: () => _loginUserControllers.signOutUser(context),
          // ),
        ],
      ),
      body: _isLoading
          ? const SkeletonScreen(
              itemCount: 6,
              showHeader: true,
              showTopSummary: true,
            )
          : _errorMessage != null
          ? _buildErrorView()
          : _buildMainBody(),
    );
  }

  Widget _manage(String title, {Widget? icon, VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        child: Row(
          children: [
            icon ??
                const Icon(
                  Icons.folder_open_outlined,
                  color: Colors.redAccent,
                  size: 24,
                ),
            const SizedBox(width: 12),
            googleInterText(title, fontWeight: FontWeight.w600, fontSize: 18),
            const Spacer(),
            const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}

class TotalValueCard extends StatelessWidget {
  final String totalValue;

  const TotalValueCard({super.key, required this.totalValue});

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 10,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            colors: [
              ColorTheme.color.warehouseBackgroundColor.withAlpha(700),
              ColorTheme.color.warehouseBackgroundColor.withAlpha(500),
              ColorTheme.color.warehouseBackgroundColor.withAlpha(200),
              ColorTheme.color.warehouseBackgroundColor,
              Color(0xFF2575FC),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: const [
            BoxShadow(
              color: Colors.black26,
              offset: Offset(0, 8),
              blurRadius: 12,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                googleTextSands(
                  'Total Value (with GST)',
                  color: Colors.white70,
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                ),
                const Icon(Icons.inventory_2_outlined, color: Colors.white70),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                googleInterText(
                  '₹',
                  color: Colors.white,
                  fontSize: 34,
                  fontWeight: FontWeight.w900,
                ),
                const SizedBox(width: 6),
                googleInterText(
                  totalValue.replaceAll('₹', ''),
                  color: Colors.white,
                  fontSize: 34,
                  fontWeight: FontWeight.w900,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class DataStatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color? valueColor;
  final VoidCallback? onTap;

  const DataStatCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    this.valueColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final Color color = valueColor ?? Colors.grey.shade800;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Card(
        color: const Color.fromARGB(231, 255, 255, 255),
        elevation: 5,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 20),
          child: Row(
            mainAxisSize: MainAxisSize.max,
            children: [
              Icon(icon, size: 28, color: color),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min, // ✅ VERY IMPORTANT
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      // ✅ prevents vertical overflow
                      child: googleTextSands(
                        title,
                        fontSize: 15, // slightly smaller
                        fontWeight: FontWeight.w600,
                        color: color,
                        maxLines: 1, // ✅ prevents wrapping overflow
                      ),
                    ),

                    const SizedBox(height: 2),

                    Flexible(
                      child: googleInterText(
                        value,
                        fontSize: 20, // slightly smaller
                        fontWeight: FontWeight.w800,
                        color: color,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatItem {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final ProductFilter filter;

  _StatItem({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.filter,
  });
}
