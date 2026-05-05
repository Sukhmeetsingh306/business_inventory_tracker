import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../api/controllers/customer_controllers_api.dart';
import '../../../../api/controllers/sales_controller_api.dart';
import '../../../../api/model/login_model_api.dart';
import '../../../../api/model/sale_return_model_api.dart';
import '../../../../globals_variables.dart';
import '../../../../utils/fonts/google_fonts_utils.dart';
import '../../../../utils/theme/color/color_theme.dart';
import '../../customer_account_screen.dart';
import '../../return_invoice/return_invoice_preview_screen.dart';

import 'package:go_router/go_router.dart';

class CustomerReturnsFullScreen extends StatefulWidget {
  final String customerId;
  final LoginModelApi user;
  final String? customerName;
  final List? initialReturns;

  const CustomerReturnsFullScreen({
    super.key,
    required this.customerId,
    required this.user,
    this.customerName,
    this.initialReturns,
  });

  static String routeName(String companyName, String customerId) =>
      "/$companyName/customers/$customerId/returns";

  @override
  State<CustomerReturnsFullScreen> createState() =>
      _CustomerReturnsFullScreenState();
}

class _CustomerReturnsFullScreenState extends State<CustomerReturnsFullScreen> {
  final CustomerControllersApi _api = CustomerControllersApi();
  final SalesControllersApi _salesApi = SalesControllersApi();

  List<SaleReturnModelApi> _returns = [];
  Map<String, dynamic> customer = {};

  bool _isLoading = true;

  int _page = 1;
  int _totalReturns = 0;
  final int _limit = 10;

  bool _hasMore = true;
  bool _isFetchingMore = false;
  bool _showSearchBar = false;

  String _searchQuery = "";
  String? _startDate;
  String? _endDate;

  double _totalReturnAmount = 0;

  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  Timer? _debounce;

  @override
  void initState() {
    super.initState();

    _isLoading = false;

    _fetchReturns();

    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _fetchReturns();
    }
  }

  void _onSearchChanged(String value) {
    final trimmed = value.trim();

    _debounce?.cancel();

    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;

      if (_searchQuery != trimmed) {
        _searchQuery = trimmed;

        if (_scrollController.hasClients) {
          _scrollController.jumpTo(0);
        }

        _fetchReturns(isRefresh: true);
      }
    });
  }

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

  void _showDateFilter() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );

    if (picked != null) {
      setState(() {
        _startDate = picked.start.toIso8601String();
        _endDate = picked.end.toIso8601String();
      });

      _fetchReturns(isRefresh: true);
    }
  }

  Future<void> _fetchReturns({bool isRefresh = false}) async {
    if (_isFetchingMore) return;

    if (isRefresh) {
      _page = 1;
      _returns.clear();
      _hasMore = true;
    }

    if (!_hasMore) return;

    setState(() => _isFetchingMore = true);

    try {
      final result = await _api.fetchCustomerReturnsPaginated(
        context: context,
        customerId: widget.customerId,
        webUri: webUri,
        page: _page,
        limit: _limit,
        search: _searchQuery,
        startDate: _startDate,
        endDate: _endDate,
      );

      setState(() {
        if (isRefresh) {
          _returns = result.returns;
        } else {
          _returns.addAll(result.returns);
        }

        _totalReturns = result.total;
        _totalReturnAmount = result.totalAmount;

        _hasMore = result.returns.length == _limit;
        _page++;
      });
    } catch (e) {
      debugPrint("Fetch returns error: $e");
    }

    setState(() => _isFetchingMore = false);
  }

  void _clearFilters() {
    setState(() {
      _searchQuery = "";
      _startDate = null;
      _endDate = null;
      _searchController.clear();
    });

    _fetchReturns(isRefresh: true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color.fromRGBO(2, 70, 166, 1),
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
        title: googleInterText(
          widget.customerName ?? customer["customer"]?["name"] ?? "Returns",
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 22,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list, color: Colors.white),
            onPressed: _showDateFilter, // Assuming you have this method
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
          _buildSearchAndFilter(),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),

            child: buildStatCardDetail(
              'Total Returns',
              '$_totalReturns',
              Icons.keyboard_return,
              ColorTheme.color.returnColor,
              isLarge: true,
              showBadge: false,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                googleInterText(
                  "Returns",
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
                googleInterText(
                  "Total: ${_totalReturnAmount.toStringAsFixed(2)}",
                  fontSize: 14,
                  color: Colors.grey,
                ),
              ],
            ),
          ),

          if (_searchQuery.isNotEmpty || _startDate != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Wrap(
                spacing: 8,
                children: [
                  if (_searchQuery.isNotEmpty)
                    Chip(label: Text("Search: $_searchQuery")),
                  if (_startDate != null)
                    const Chip(label: Text("Date Filter Applied")),
                  ActionChip(
                    label: const Text("Clear"),
                    onPressed: _clearFilters,
                  ),
                ],
              ),
            ),

          const SizedBox(height: 6),

          /// 🔥 ONLY CONTENT CHANGES
          Expanded(child: _buildContent()),
        ],
      ),
    );
  }

  Widget _buildNoSearchResult() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off, size: 70, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          googleInterText(
            "No results found",
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
          const SizedBox(height: 8),
          googleInterText(
            "Try changing your search or filters",
            fontSize: 14,
            color: Colors.grey,
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _clearFilters,
            child: const Text("Clear Filters"),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    if (_isFetchingMore && _returns.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_returns.isEmpty && (_searchQuery.isNotEmpty || _startDate != null)) {
      return SingleChildScrollView(child: _buildNoSearchResult());
    }

    if (_returns.isEmpty) {
      return _buildEmptyState();
    }

    return _buildReturnsList();
  }

  Widget _buildReturnsList() {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(16),
      itemCount: _returns.length + 1,
      itemBuilder: (context, index) {
        if (index < _returns.length) {
          return _buildReturnTile(_returns[index]);
        } else {
          return _buildLoader();
        }
      },
    );
  }

  Widget _buildLoader() {
    if (!_hasMore) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: googleInterText(
            "No more returns",
            fontSize: 14,
            color: Colors.grey,
          ),
        ),
      );
    }

    return const Padding(
      padding: EdgeInsets.all(16),
      child: Center(child: CircularProgressIndicator()),
    );
  }

  Widget _buildReturnTile(SaleReturnModelApi? item) {
    final amount = item!.totalReturnAmount;

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () async {
          final returnData = item;
          final originalSale = await _salesApi.fetchSaleById(
            context: context,
            saleId: returnData.originalSale,
            webUri: webUri,
          );

          context.push(
            ReturnInvoicePreviewScreen.routeName(
              widget.user.companyName,
              returnData.id,
            ),
            extra: {
              "returnData": returnData,
              "saleData": originalSale,
              "user": widget.user,
            },
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              /// ICON
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.keyboard_return,
                  color: Colors.orange.shade600,
                ),
              ),

              const SizedBox(width: 16),

              /// DETAILS
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    googleInterText(
                      'Return #${item.returnInvoiceNo ?? "N/A"}',
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                    const SizedBox(height: 4),
                    googleInterText(
                      "Invoice #${item.originalInvoiceNo ?? ""}",
                      fontSize: 13,
                      color: Colors.grey.shade600,
                    ),
                  ],
                ),
              ),

              /// AMOUNT
              googleInterText(
                '₹${amount.toStringAsFixed(2)}',
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.orange.shade700,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    if (_returns.isEmpty && !_isLoading) {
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
              'No Returns yet',
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade700,
            ),
            const SizedBox(height: 8),
            googleInterText(
              'Your returns will appear here once you create them',
              fontSize: 14,
              color: Colors.grey.shade500,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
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
                'All returns loaded',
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
            'Loading more returns...',
            fontSize: 14,
            color: Colors.grey.shade600,
          ),
        ],
      ),
    );
  }
}
