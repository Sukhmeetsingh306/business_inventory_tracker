import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../api/controllers/customer_controllers_api.dart';
import '../../api/model/login_model_api.dart';
import '../../api/model/sales_model_api.dart';
import '../../globals_variables.dart';
import '../sales/invoice/invoice_preview_screen.dart';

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
      appBar: AppBar(title: const Text("All Sales")),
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
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: "Search...",
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _isLoading
                  ? const Padding(
                      padding: EdgeInsets.all(10),
                      child: SizedBox(
                        height: 15,
                        width: 15,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : null,
            ),
            onChanged: _onSearchChanged,
          ),

          const SizedBox(height: 10),

          /// 🎯 Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildFilterChip("All"),
                _buildFilterChip("Paid"),
                _buildFilterChip("Unpaid"),
                _buildFilterChip("Partial"),
                _buildFilterChip("Cancelled"),
              ],
            ),
          ),
        ],
      ),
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
