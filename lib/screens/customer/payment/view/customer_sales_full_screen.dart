import 'dart:async';

import 'package:business_inventory_app/screens/customer/customer_account_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../api/controllers/customer_controllers_api.dart';
import '../../../../api/model/login_model_api.dart';
import '../../../../api/model/sales_model_api.dart';
import '../../../../globals_variables.dart';
import '../../../../utils/fonts/google_fonts_utils.dart';
import '../../../../utils/theme/color/color_theme.dart';
import '../../../sales/invoice/invoice_preview_screen.dart';

class CustomerSalesFullScreen extends StatefulWidget {
  final String customerId;
  final LoginModelApi user;
  final SaleModelApi? sale;
  final String? customerName;

  const CustomerSalesFullScreen({
    super.key,
    required this.customerId,
    required this.user,
    this.sale,
    this.customerName,
  });

  static String routeName(String companyName, String customerId) =>
      "/$companyName/customers/$customerId/sales";

  @override
  State<CustomerSalesFullScreen> createState() =>
      _CustomerSalesFullScreenState();
}

class _CustomerSalesFullScreenState extends State<CustomerSalesFullScreen> {
  final CustomerControllersApi _api = CustomerControllersApi();

  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  List<SaleModelApi> _sales = [];
  Map<String, dynamic> customer = {};

  int _page = 1;
  int _totalSales = 0;

  final int _limit = 15;

  bool _isLoading = false;
  bool _hasMore = true;
  bool _showSearchBar = false;

  String _searchQuery = "";
  String _selectedFilter = "All";
  String _paymentStatusFilter = "All";

  SaleModelApi? _currentSale;

  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _fetchSales();
    _fetchCustomerName();

    if (widget.sale != null) {
      _currentSale = widget.sale!;
    }
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _fetchSales();
    }
  }

  Future<void> _fetchCustomerName() async {
    try {
      final data = await _api.getCustomerAccount(
        context: context,
        customerId: widget.customerId,
        webUri: webUri,
      );

      setState(() {
        customer = data!;
      });
    } catch (e) {
      debugPrint("Error fetching customer: $e");
    }
  }

  void _onSearchChanged(String value) {
    final trimmed = value.trim();

    _debounce?.cancel();

    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;

      if (_searchQuery != trimmed) {
        _searchQuery = trimmed;
        _scrollController.jumpTo(0);
        _fetchSales(isRefresh: true);
      }
    });
  }

  Future<void> _fetchSales({bool isRefresh = false}) async {
    if (_isLoading) return;

    if (isRefresh) {
      _page = 1;
      _sales.clear();
      _hasMore = true;
    }

    if (!_hasMore) return;

    setState(() => _isLoading = true);

    try {
      final result = await _api.fetchCustomerSalesPaginated(
        context: context,
        customerId: widget.customerId,
        webUri: webUri,
        page: _page,
        limit: _limit,
        search: _searchQuery,
        status: _selectedFilter == "Cancelled" ? "Cancelled" : null,
        paymentStatus:
            (_selectedFilter == "Paid" ||
                _selectedFilter == "Unpaid" ||
                _selectedFilter == "Partial")
            ? _selectedFilter
            : null,
      );

      setState(() {
        if (isRefresh) {
          _sales = result.sales;
        } else {
          _sales.addAll(result.sales);
        }

        _totalSales = result.total;

        _hasMore = result.sales.length == _limit;
        _page++;
      });
    } catch (e) {
      debugPrint("Fetch sales error: $e");
    }

    setState(() => _isLoading = false);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color.fromRGBO(
          2,
          70,
          166,
          1,
        ), // Your Warehouse Blue
        elevation: 6,
        centerTitle: true,
        // Ensure the back button and icons stay crisp white
        iconTheme: const IconThemeData(color: Colors.white),
        title: googleInterText(
          widget.customerName ?? customer["name"] ?? "Customer Sales",
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: 24,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list, color: Colors.white),
            onPressed: _showFilterSheet, // Assuming you have this method
          ),
          IconButton(
            icon: Icon(
              _showSearchBar ? Icons.search_off : Icons.search,
              color: Colors.white,
            ),
            onPressed: () {
              setState(() => _showSearchBar = !_showSearchBar);
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : LayoutBuilder(
              builder: (context, constraints) {
                bool isLargeScreen = constraints.maxWidth > 900;

                if (isLargeScreen) {
                  return _buildWeb();
                } else {
                  return _buildMobile();
                }
              },
            ),
    );
  }

  Widget _buildWeb() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 4,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: buildStatCardDetail(
              'Total Invoices',
              '$_totalSales',
              Icons.receipt_long,
              ColorTheme.color.warehouseBackgroundColor,
              isLarge: true,
              showBadge: false,
            ),
          ),
        ),
        Container(
          width: 2,
          margin: const EdgeInsets.symmetric(horizontal: 16),
          color: Colors.transparent,
        ),
        Expanded(
          flex: 6,
          child: Column(
            children: [
              _buildSearchAndFilter(), // 👈 added here

              Expanded(
                child: RefreshIndicator(
                  onRefresh: () => _fetchSales(isRefresh: true),
                  child: ListView.builder(
                    controller: _scrollController,
                    itemCount: _sales.length + 1,
                    itemBuilder: (context, index) {
                      if (index == _sales.length) {
                        return _buildLoader();
                      }

                      final sale = _sales[index];
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: _buildSaleTileAdvanced(sale),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMobile() {
    return Column(
      children: [
        /// 🔍 SEARCH + FILTER
        _buildSearchAndFilter(),

        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: buildStatCardDetail(
            'Total Invoices',
            '$_totalSales',
            Icons.receipt_long,
            ColorTheme.color.warehouseBackgroundColor,
            isLarge: true,
            showBadge: false,
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => _fetchSales(isRefresh: true),
            child: ListView.builder(
              controller: _scrollController,
              itemCount: _sales.length + 1,
              itemBuilder: (context, index) {
                if (index == _sales.length) {
                  return _buildLoader();
                }

                final sale = _sales[index];
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _buildSaleTileAdvanced(sale),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  /// 🔍 SEARCH + FILTER UI
  Widget _buildSearchAndFilter() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          /// 🔍 Search Field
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
                  hintText: 'Search Sale by invoice, price or name...',
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _showSearchBar = false);
                    },
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onChanged: _onSearchChanged,
              ),
            ),
            secondChild: const SizedBox(
              width: double.infinity,
            ), // Maintains width during animation
          ),
        ],
      ),
    );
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
              /// Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  googleInterText(
                    "Filter Sales",
                    color: ColorTheme.color.warehouseBackgroundColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 25,
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _selectedFilter = "All";
                      });
                      _scrollController.jumpTo(0);
                      _fetchSales(isRefresh: true);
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

              /// Filters
              _buildSheetOption("All"),
              const Divider(height: 1),
              _buildSheetOption("Paid"),
              const Divider(height: 1),
              _buildSheetOption("Unpaid"),
              const Divider(height: 1),
              _buildSheetOption("Partial"),
              const Divider(height: 1),
              _buildSheetOption("Cancelled"),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSheetOption(String status) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: googleInterTextLato(
        status,
        fontWeight: FontWeight.w500,
        fontSize: 16,
      ),
      trailing: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        transitionBuilder: (child, animation) =>
            ScaleTransition(scale: animation, child: child),
        child: _selectedFilter == status
            ? Icon(
                Icons.check,
                color: Colors.green.shade600,
                size: 22,
                key: ValueKey(status),
              )
            : const SizedBox.shrink(key: ValueKey("empty")),
      ),
      onTap: () {
        setState(() {
          _selectedFilter = status;
        });

        _scrollController.jumpTo(0);
        _fetchSales(isRefresh: true);

        Navigator.pop(context);
      },
    );
  }

  Widget _buildSaleTileAdvanced(SaleModelApi sale) {
    final isCancelled = sale.status == "Cancelled";
    final statusText = isCancelled ? "Cancelled" : sale.paymentStatus;
    final statusColor = getPaymentStatusColor(statusText);

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          if (kIsWeb) {
            context.go(
              '/${widget.user.companyName}/sales/${sale.id}',
              extra: {'user': widget.user, 'sale': sale},
            );
          } else {
            context.push(
              '/${widget.user.companyName}/sales/${sale.id}',
              extra: {'user': widget.user, 'sale': sale},
            );
          }
          ;
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: getPaymentStatusColor(
                    sale.status == "Cancelled"
                        ? "Cancelled"
                        : sale.paymentStatus,
                  ).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.receipt,
                  color: getPaymentStatusColor(
                    sale.status == "Cancelled"
                        ? "Cancelled"
                        : sale.paymentStatus,
                  ),
                ),
              ),

              const SizedBox(width: 16),

              /// 📌 DETAILS
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    /// Invoice + Customer Name
                    googleInterText(
                      'Invoice #${sale.invoiceNo ?? "N/A"}',
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),

                    const SizedBox(height: 4),

                    googleInterText(
                      sale.createdAt != null
                          ? _formatDate(sale.createdAt!)
                          : "",
                      fontSize: 14,
                      color: Colors.grey.shade600,
                    ),
                  ],
                ),
              ),

              /// 💰 AMOUNT + STATUS
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  /// AMOUNT
                  googleInterText(
                    "₹${sale.grandTotal.toStringAsFixed(2)}",
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: getPaymentStatusColor(
                      sale.status == "Cancelled"
                          ? "Cancelled"
                          : sale.paymentStatus,
                    ),
                  ),

                  const SizedBox(height: 4),

                  /// 🏷 STATUS BADGE
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: getPaymentStatusColor(
                          sale.status == "Cancelled"
                              ? "Cancelled"
                              : sale.paymentStatus,
                        ),
                      ),
                    ),
                    child: googleInterText(
                      statusText,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: getPaymentStatusColor(
                        sale.status == "Cancelled"
                            ? "Cancelled"
                            : sale.paymentStatus,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color getPaymentStatusColor(String paymentStatus) {
    switch (paymentStatus) {
      case 'Paid':
        return Colors.green;
      case 'Unpaid':
        return const Color.fromARGB(218, 243, 84, 73);
      case 'Partial':
        return Colors.orange;
      case 'Cancelled':
        return ColorTheme.color.deleteColor;
      default:
        return Colors.grey;
    }
  }

  Widget _buildLoader() {
    if (_sales.isEmpty && !_isLoading) {
      return Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.receipt_long_outlined,
              size: 72,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 20),
            googleInterText(
              'No sales yet',
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade700,
            ),
            const SizedBox(height: 8),
            googleInterText(
              'Your sales will appear here once you create them',
              fontSize: 14,
              color: Colors.grey.shade500,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            // Optional CTA button
            OutlinedButton.icon(
              onPressed: () {
                // Navigate to create sale
                // context.push('/create-sale');
              },
              icon: const Icon(Icons.add, size: 18),
              label: googleInterText(
                'Create First Sale',
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
              style: OutlinedButton.styleFrom(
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

    if (!_hasMore) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.verified, color: Colors.green.shade500, size: 18),
              const SizedBox(width: 8),
              googleInterText(
                'All sales loaded',
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Colors.grey.shade600,
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 36,
            height: 36,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              valueColor: AlwaysStoppedAnimation<Color>(Colors.green.shade600),
            ),
          ),
          const SizedBox(height: 16),
          googleInterText(
            'Loading more sales...',
            fontSize: 14,
            color: Colors.grey.shade600,
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return "${date.day}/${date.month}/${date.year}";
  }
}
