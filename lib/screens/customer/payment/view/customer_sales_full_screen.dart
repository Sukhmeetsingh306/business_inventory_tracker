import 'dart:async';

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

  const CustomerSalesFullScreen({
    super.key,
    required this.customerId,
    required this.user,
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

  int _page = 1;
  final int _limit = 15;

  bool _isLoading = false;
  bool _hasMore = true;
  bool _showSearchBar = false;

  String _searchQuery = "";
  String _selectedFilter = "All";
  String _paymentStatusFilter = "All";

  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _fetchSales();

    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _fetchSales();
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
          _sales = result;
        } else {
          _sales.addAll(result);
        }

        _hasMore = result.length == _limit;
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
          "All Sales",
          color: Colors.white, // Pure white for high contrast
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
      body: Column(
        children: [
          /// 🔍 SEARCH + FILTER
          _buildSearchAndFilter(),

          /// 📋 LIST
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
                  return _buildSaleTile(sale);
                },
              ),
            ),
          ),
        ],
      ),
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

  Widget _buildFilterChip(String status) {
    final isSelected = _selectedFilter == status;

    return ChoiceChip(
      label: Text(status),
      selected: isSelected,
      onSelected: (_) {
        setState(() {
          _selectedFilter = status;
        });
        _scrollController.jumpTo(0);
        _fetchSales(isRefresh: true);
      },
    );
  }

  /// 📄 SALE TILE
  Widget _buildSaleTile(SaleModelApi sale) {
    return ListTile(
      title: Text("Invoice #${sale.invoiceNo}"),
      subtitle: Text("${sale.customerName}"),
      // • ${_formatDate(sale.createdAt)}"),
      trailing: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            "₹${sale.grandTotal.toStringAsFixed(2)}",
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          Text(
            sale.status == "Cancelled" ? "Cancelled" : sale.paymentStatus,
            style: TextStyle(
              color: sale.status == "Cancelled"
                  ? Colors.grey
                  : _getStatusColor(sale.paymentStatus),
              fontSize: 12,
            ),
          ),
        ],
      ),
      onTap: () {
        context.push(
          InvoicePreviewScreen.routeName(widget.user.companyName),
          extra: {'user': widget.user, 'sale': sale},
        );
      },
    );
  }

  /// 🔄 LOADER
  Widget _buildLoader() {
    if (!_hasMore) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: Text("No more data")),
      );
    }

    return const Padding(
      padding: EdgeInsets.all(16),
      child: Center(child: CircularProgressIndicator()),
    );
  }

  /// 🧠 HELPERS
  Color _getStatusColor(String status) {
    switch (status) {
      case "Paid":
        return Colors.green;
      case "Unpaid":
        return Colors.red;
      case "Partial":
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  String _formatDate(DateTime date) {
    return "${date.day}/${date.month}/${date.year}";
  }
}
