import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../api/controllers/customer_controllers_api.dart';
import '../../../../api/controllers/sales_controller_api.dart';
import '../../../../api/model/login_model_api.dart';
import '../../../../api/model/sale_return_model_api.dart';
import '../../../../globals_variables.dart';
import '../../../../utils/fonts/google_fonts_utils.dart';
import '../../../../utils/theme/color/color_theme.dart';
import '../../customer_account_screen.dart';
import '../../return_invoice/return_invoice_preview_screen.dart';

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

  @override
  void dispose() {
    _debounce?.cancel();
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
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
            secondChild: const SizedBox(width: double.infinity),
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

    if (mounted) {
      setState(() => _isFetchingMore = false);
    }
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

  String _formatDateChip(String? iso) {
    if (iso == null) return "";
    final date = DateTime.tryParse(iso);
    if (date == null) return "";
    return "${date.day}/${date.month}/${date.year}";
  }

  @override
  Widget build(BuildContext context) {
    final title =
        widget.customerName ?? customer["customer"]?["name"] ?? "Returns";

    return Scaffold(
      backgroundColor: const Color(0xffF7F8FA),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: const Color.fromRGBO(2, 70, 166, 1),
        iconTheme: const IconThemeData(color: Colors.white),
        centerTitle: true,
        title: googleInterText(
          title,
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 20,
        ),
        actions: [
          IconButton(
            tooltip: "Filter by date",
            icon: const Icon(Icons.filter_list_rounded, color: Colors.white),
            onPressed: _showDateFilter,
          ),
          IconButton(
            tooltip: _showSearchBar ? "Hide search" : "Show search",
            icon: Icon(
              _showSearchBar ? Icons.search_off_rounded : Icons.search_rounded,
              color: Colors.white,
            ),
            onPressed: () {
              setState(() => _showSearchBar = !_showSearchBar);
            },
          ),
        ],
      ),
      body: _isLoading
          ? const CircularProgressIndicator()
          : LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth > 900) {
                  return _buildWeb(title, true);
                } else {
                  return _buildMobile(title, false);
                }
              },
            ),
    );
  }

  Widget _buildWeb(final title, bool isLargeScreen) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        /// LEFT PANEL
        Expanded(
          flex: 4,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                child: Column(
                  children: [
                    _buildHeaderSummary(title, isLargeScreen),
                    const SizedBox(height: 12),
                    _buildQuickStats(isLargeScreen),
                    if (_searchQuery.isNotEmpty || _startDate != null) ...[
                      const SizedBox(height: 12),
                      _buildActiveFilters(),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),

        /// RIGHT PANEL ✅ FIXED
        Expanded(
          flex: 6,
          child: Column(
            children: [
              _buildSearchAndFilter(),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                child: Row(
                  children: [
                    googleInterText(
                      "Return History",
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.orange.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: googleInterText(
                        "₹${_totalReturnAmount.toStringAsFixed(2)}",
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.orange.shade700,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(child: _buildContent()),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMobile(final title, bool isLargeScreen) {
    return Column(
      children: [
        _buildSearchAndFilter(),

        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
          child: Column(
            children: [
              _buildHeaderSummary(title, isLargeScreen),
              const SizedBox(height: 12),
              _buildQuickStats(isLargeScreen),
              if (_searchQuery.isNotEmpty || _startDate != null) ...[
                const SizedBox(height: 12),
                _buildActiveFilters(),
              ],
            ],
          ),
        ),

        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
          child: Row(
            children: [
              googleInterText(
                "Return History",
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: googleInterText(
                  "₹${_totalReturnAmount.toStringAsFixed(2)}",
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.orange.shade700,
                ),
              ),
            ],
          ),
        ),

        Expanded(child: _buildContent()),
      ],
    );
  }

  Widget _buildHeaderSummary(String title, bool isLargeScreen) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color.fromRGBO(2, 70, 166, 1),
            Color.fromRGBO(33, 105, 210, 1),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: const Color.fromRGBO(2, 70, 166, 1).withOpacity(0.12),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: isLargeScreen
          ? Column(
              children: [
                SizedBox(height: 25),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.assignment_return_rounded,
                    color: Colors.white,
                    size: 100,
                  ),
                ),
                SizedBox(height: 20),
                googleInterText(
                  title,
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
                const SizedBox(height: 15),
                googleInterText(
                  "Track customer return invoices and amounts",
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                  color: Colors.white.withOpacity(0.88),
                ),
              ],
            )
          : Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.assignment_return_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      googleInterText(
                        title,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                      const SizedBox(height: 4),
                      googleInterText(
                        "Track customer return invoices and amounts",
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Colors.white.withOpacity(0.88),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildQuickStats(bool isLargeScreen) {
    return isLargeScreen
        ? Row(
            children: [
              Expanded(
                child: _buildStatMiniCardWeb(
                  title: "Total Returns",
                  value: "$_totalReturns",
                  icon: Icons.keyboard_return_rounded,
                  color: ColorTheme.color.returnColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatMiniCardWeb(
                  title: "Total Amount",
                  value: "₹${_totalReturnAmount.toStringAsFixed(2)}",
                  icon: Icons.account_balance_wallet_rounded,
                  color: Colors.orange.shade700,
                ),
              ),
            ],
          )
        : Row(
            children: [
              Expanded(
                child: _buildStatMiniCard(
                  title: "Total Returns",
                  value: "$_totalReturns",
                  icon: Icons.keyboard_return_rounded,
                  color: ColorTheme.color.returnColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatMiniCard(
                  title: "Total Amount",
                  value: "₹${_totalReturnAmount.toStringAsFixed(2)}",
                  icon: Icons.account_balance_wallet_rounded,
                  color: Colors.orange.shade700,
                ),
              ),
            ],
          );
  }

  Widget _buildStatMiniCardWeb({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      height: 92,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withOpacity(0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                googleInterText(
                  title,
                  fontSize: 13,
                  color: Colors.grey.shade600,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                googleInterText(
                  value,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatMiniCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                googleInterText(
                  title,
                  fontSize: 12,
                  color: Colors.grey.shade600,
                ),
                const SizedBox(height: 4),
                googleInterText(
                  value,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveFilters() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          if (_searchQuery.isNotEmpty)
            Chip(
              avatar: const Icon(Icons.search, size: 16),
              label: Text("Search: $_searchQuery"),
              backgroundColor: Colors.white,
              shape: StadiumBorder(
                side: BorderSide(color: Colors.grey.shade300),
              ),
            ),
          if (_startDate != null)
            Chip(
              avatar: const Icon(Icons.date_range, size: 16),
              label: Text(
                _endDate != null
                    ? "${_formatDateChip(_startDate)} - ${_formatDateChip(_endDate)}"
                    : "Date filter applied",
              ),
              backgroundColor: Colors.white,
              shape: StadiumBorder(
                side: BorderSide(color: Colors.grey.shade300),
              ),
            ),
          ActionChip(
            avatar: const Icon(Icons.close, size: 16),
            label: const Text("Clear"),
            onPressed: _clearFilters,
            backgroundColor: Colors.red.withOpacity(0.08),
            side: BorderSide(color: Colors.red.shade100),
          ),
        ],
      ),
    );
  }

  Widget _buildNoSearchResult() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search_off_rounded,
              size: 72,
              color: Colors.grey.shade400,
            ),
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
              color: Colors.grey.shade600,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _clearFilters,
              icon: const Icon(Icons.refresh),
              label: const Text("Clear Filters"),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color.fromRGBO(2, 70, 166, 1),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_isFetchingMore && _returns.isEmpty) {
      return _buildInitialLoader();
    }

    if (_returns.isEmpty && (_searchQuery.isNotEmpty || _startDate != null)) {
      return SingleChildScrollView(child: _buildNoSearchResult());
    }

    if (_returns.isEmpty) {
      return _buildEmptyState();
    }

    return _buildReturnsList();
  }

  Widget _buildInitialLoader() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 34,
            height: 34,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              valueColor: AlwaysStoppedAnimation<Color>(Colors.orange.shade700),
            ),
          ),
          const SizedBox(height: 14),
          googleInterText(
            "Loading returns...",
            fontSize: 14,
            color: Colors.grey.shade600,
          ),
        ],
      ),
    );
  }

  Widget _buildReturnsList() {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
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
        padding: const EdgeInsets.all(20),
        child: Center(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.verified_rounded,
                color: Colors.green.shade500,
                size: 18,
              ),
              const SizedBox(width: 8),
              googleInterText(
                "All returns loaded",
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
            width: 32,
            height: 32,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              valueColor: AlwaysStoppedAnimation<Color>(Colors.orange.shade700),
            ),
          ),
          const SizedBox(height: 12),
          googleInterText(
            "Loading more returns...",
            fontSize: 14,
            color: Colors.grey.shade600,
          ),
        ],
      ),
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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    googleInterText(
                      'Return #${item.returnInvoiceNo}',
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                    const SizedBox(height: 4),
                    googleInterText(
                      "Invoice #${item.originalInvoiceNo}",
                      fontSize: 13,
                      color: Colors.grey.shade600,
                    ),
                  ],
                ),
              ),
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
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.assignment_return_outlined,
              size: 76,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 20),
            googleInterText(
              'No returns yet',
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade700,
            ),
            const SizedBox(height: 8),
            googleInterText(
              'Customer return invoices will appear here once they are created',
              fontSize: 14,
              color: Colors.grey.shade500,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
