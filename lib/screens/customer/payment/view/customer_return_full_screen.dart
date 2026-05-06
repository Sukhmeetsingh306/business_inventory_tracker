import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../api/controllers/customer_controllers_api.dart';
import '../../../../api/controllers/sales_controller_api.dart';
import '../../../../api/model/login_model_api.dart';
import '../../../../api/model/sale_return_model_api.dart';
import '../../../../api/model/sales_model_api.dart';
import '../../../../globals_variables.dart';
import '../../../../utils/code/screen/stats_screen_code.dart';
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
    DateTime? tempStart = _startDate != null
        ? DateTime.tryParse(_startDate!)
        : null;
    DateTime? tempEnd = _endDate != null ? DateTime.tryParse(_endDate!) : null;

    await showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            String formatDate(DateTime? date) {
              if (date == null) return "Select date";
              return "${date.day}/${date.month}/${date.year}";
            }

            Future<void> pickStartDate() async {
              final picked = await showDatePicker(
                context: context,
                initialDate: tempStart ?? DateTime.now(),
                firstDate: DateTime(2022),
                lastDate: DateTime.now(),
              );

              if (picked != null) {
                setDialogState(() {
                  tempStart = picked;
                  if (tempEnd != null && tempEnd!.isBefore(tempStart!)) {
                    tempEnd = tempStart;
                  }
                });
              }
            }

            Future<void> pickEndDate() async {
              final picked = await showDatePicker(
                context: context,
                initialDate: tempEnd ?? tempStart ?? DateTime.now(),
                firstDate: tempStart ?? DateTime(2022),
                lastDate: DateTime.now(),
              );

              if (picked != null) {
                setDialogState(() {
                  tempEnd = picked;
                });
              }
            }

            return Dialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              child: Container(
                width: 420,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    /// Header
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.blue.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.filter_alt_rounded,
                            color: Colors.blue.shade700,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: googleInterText(
                            "Filter Returns by Date",
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),

                    const SizedBox(height: 18),

                    /// Start Date
                    _buildDateFieldTile(
                      label: "Start Date",
                      value: formatDate(tempStart),
                      icon: Icons.calendar_month_rounded,
                      onTap: pickStartDate,
                    ),

                    const SizedBox(height: 12),

                    /// End Date
                    _buildDateFieldTile(
                      label: "End Date",
                      value: formatDate(tempEnd),
                      icon: Icons.event_rounded,
                      onTap: pickEndDate,
                    ),

                    const SizedBox(height: 20),

                    /// Quick filters
                    Align(
                      alignment: Alignment.centerLeft,
                      child: googleInterText(
                        "Quick Select",
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade700,
                      ),
                    ),

                    const SizedBox(height: 10),

                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _buildQuickDateChip(
                          label: "Today",
                          onTap: () {
                            final now = DateTime.now();
                            setDialogState(() {
                              tempStart = DateTime(
                                now.year,
                                now.month,
                                now.day,
                              );
                              tempEnd = DateTime(now.year, now.month, now.day);
                            });
                          },
                        ),
                        _buildQuickDateChip(
                          label: "Last 7 Days",
                          onTap: () {
                            final now = DateTime.now();
                            setDialogState(() {
                              tempStart = now.subtract(const Duration(days: 6));
                              tempEnd = now;
                            });
                          },
                        ),
                        _buildQuickDateChip(
                          label: "This Month",
                          onTap: () {
                            final now = DateTime.now();
                            setDialogState(() {
                              tempStart = DateTime(now.year, now.month, 1);
                              tempEnd = now;
                            });
                          },
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    /// Buttons
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              setState(() {
                                _startDate = null;
                                _endDate = null;
                              });
                              Navigator.pop(context);
                              _fetchReturns(isRefresh: true);
                            },
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: googleInterText(
                              "Clear",
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              setState(() {
                                _startDate = tempStart?.toIso8601String();
                                _endDate = tempEnd?.toIso8601String();
                              });
                              Navigator.pop(context);
                              _fetchReturns(isRefresh: true);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color.fromRGBO(
                                2,
                                70,
                                166,
                                1,
                              ),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: googleInterText(
                              "Apply Filter",
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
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

  Widget _buildDateFieldTile({
    required String label,
    required String value,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 20, color: Colors.blue.shade700),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  googleInterText(
                    label,
                    fontSize: 13,
                    color: Colors.grey.shade600,
                  ),
                  const SizedBox(height: 4),
                  googleInterText(
                    value,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              size: 16,
              color: Colors.grey.shade500,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickDateChip({
    required String label,
    required VoidCallback onTap,
  }) {
    return ActionChip(
      label: Text(label),
      onPressed: onTap,
      backgroundColor: Colors.blue.withOpacity(0.08),
      side: BorderSide(color: Colors.blue.withOpacity(0.15)),
      labelStyle: TextStyle(
        color: Colors.blue.shade700,
        fontWeight: FontWeight.w600,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    );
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
                    buildHeaderSummary(
                      title: title,
                      isLargeScreen: isLargeScreen,
                      subtitle: "Track customer return invoices and amounts",
                    ),
                    const SizedBox(height: 12),
                    _buildQuickStats(isLargeScreen),
                    // if (_searchQuery.isNotEmpty || _startDate != null) ...[
                    //   const SizedBox(height: 12),
                    //   _buildActiveFilters(),
                    // ],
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
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
          child: Column(
            children: [
              buildHeaderSummary(
                title: title,
                isLargeScreen: isLargeScreen,
                subtitle: "Track customer return invoices and amounts",
              ),
              const SizedBox(height: 12),
              _buildQuickStats(isLargeScreen),
              // if (_searchQuery.isNotEmpty || _startDate != null) ...[
              //   const SizedBox(height: 12),
              //   _buildActiveFilters(),
              // ],
            ],
          ),
        ),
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
    );
  }

  Widget _buildQuickStats(bool isLargeScreen) {
    return Row(
      children: [
        Expanded(
          child: buildStatMiniCard(
            title: "Total Returns",
            value: "$_totalReturns",
            icon: Icons.keyboard_return_rounded,
            color: ColorTheme.color.returnColor,
            isLargeScreen: isLargeScreen,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: buildStatMiniCard(
            title: "Total Amount",
            value: "₹${_totalReturnAmount.toStringAsFixed(2)}",
            icon: Icons.account_balance_wallet_rounded,
            color: Colors.orange.shade700,
            isLargeScreen: isLargeScreen,
          ),
        ),
      ],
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

  Widget _buildReturnTile(SaleReturnModelApi item) {
    final amount = item.totalReturnAmount;

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () async {
          final saleReturn = item;
          // debugPrint("🔥 RETURN MODEL ORIGINAL SALE: ${item.originalSale}");

          // debugPrint("🔍 ORIGINAL SALE ID: ${saleReturn.originalSale}");

          final originalSale = await _salesApi.fetchSaleById(
            context: context,
            saleId: saleReturn.originalSale,
            webUri: webUri,
          );

          if (originalSale == null) {
            debugPrint("❌ Sale not found");
            return;
          }

          if (!context.mounted) return;

          context.push(
            ReturnInvoicePreviewScreen.routeName(
              widget.user.companyName,
              saleReturn.id,
            ),
            extra: {
              "returnData": saleReturn,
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
