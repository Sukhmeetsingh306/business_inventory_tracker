import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../api/controllers/customer_controllers_api.dart';
import '../../../../api/model/login_model_api.dart';
import '../../../../api/model/sales_model_api.dart';
import '../../../../globals_variables.dart';
import '../../../../utils/code/screen/skeleton_screen.dart';
import '../../../../utils/code/screen/stats_screen_code.dart';
import '../../../../utils/fonts/google_fonts_utils.dart';
import '../../../../utils/theme/color/color_theme.dart';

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

  bool _isLoading = true;
  bool _isFetchingMore = false;
  bool _hasMore = true;
  bool _showSearchBar = false;
  bool _isBodyRefreshing = false;
  bool _isRefreshingFromAppBar = false;

  String _searchQuery = "";
  String _selectedFilter = "All";

  String? _startDate;
  String? _endDate;

  double _totalSalesAmount = 0;
  double _cancelledSalesAmount = 0;
  double _paidAmount = 0;
  double _unpaidAmount = 0;
  double _partialAmount = 0;

  SaleModelApi? currentSale;

  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _fetchSales();
    _fetchCustomerName();

    if (widget.sale != null) {
      currentSale = widget.sale!;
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

        if (_scrollController.hasClients) {
          _scrollController.jumpTo(0);
        }

        _fetchSales(isRefresh: true);
      }
    });
  }

  Future<void> _fetchSales({bool isRefresh = false}) async {
    if (_isFetchingMore) return;

    if (isRefresh) {
      setState(() {
        _isBodyRefreshing = true;
      });
      _page = 1;
      _sales.clear();
      _hasMore = true;
    }

    if (!_hasMore) return;

    if (mounted) {
      setState(() {
        if (_sales.isEmpty) {
          _isLoading = true;
        } else {
          _isFetchingMore = true;
        }
      });
    }

    try {
      final result = await _api.fetchCustomerSalesPaginated(
        context: context,
        customerId: widget.customerId,
        webUri: webUri,
        page: _page,
        limit: _limit,
        search: _searchQuery,
        startDate: _startDate,
        endDate: _endDate,
        status: _selectedFilter == "Cancelled" ? "Cancelled" : null,
        paymentStatus:
            (_selectedFilter == "Paid" ||
                _selectedFilter == "Unpaid" ||
                _selectedFilter == "Partial")
            ? _selectedFilter
            : null,
      );

      if (!mounted) return;

      setState(() {
        if (isRefresh) {
          _sales = result.sales;
        } else {
          _sales.addAll(result.sales);
        }

        _totalSales = result.total;

        _totalSalesAmount = 0;
        _cancelledSalesAmount = 0;
        _paidAmount = 0;
        _unpaidAmount = 0;
        _partialAmount = 0;

        for (final sale in _sales) {
          final amount = sale.grandTotal;

          if (sale.status == "Cancelled") {
            _cancelledSalesAmount += amount;
            continue;
          }

          _totalSalesAmount += amount;

          switch (sale.paymentStatus) {
            case "Paid":
              _paidAmount += amount;
              break;

            case "Unpaid":
              _unpaidAmount += amount;
              break;

            case "Partial":
              _partialAmount += amount;
              break;
          }
        }

        _hasMore = result.sales.length == _limit;
        _page++;
        _isBodyRefreshing = false;
      });
    } catch (e) {
      debugPrint("Fetch sales error: $e");
    }

    if (mounted) {
      setState(() {
        _isLoading = false;
        _isFetchingMore = false;
        _isBodyRefreshing = false;
      });
    }
  }

  void _clearFilters() {
    setState(() {
      _searchQuery = "";
      _selectedFilter = "All";

      _startDate = null;
      _endDate = null;

      _searchController.clear();
    });

    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }

    _fetchSales(isRefresh: true);
  }

  Future<void> _refreshScreen() async {
    if (_isRefreshingFromAppBar) return;

    setState(() {
      _isRefreshingFromAppBar = true;
      _isBodyRefreshing = true;
    });

    try {
      _page = 1;

      _sales.clear();

      _hasMore = true;

      await _fetchSales(isRefresh: true);
    } finally {
      if (mounted) {
        setState(() {
          _isRefreshingFromAppBar = false;
          _isBodyRefreshing = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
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
                            "Filter Sales by Date",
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
                    buildDateFieldTile(
                      label: "Start Date",
                      value: formatDate(tempStart),
                      icon: Icons.calendar_month_rounded,
                      onTap: pickStartDate,
                    ),

                    const SizedBox(height: 12),

                    /// End Date
                    buildDateFieldTile(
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
                        buildQuickDateChip(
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
                        buildQuickDateChip(
                          label: "Last 7 Days",
                          onTap: () {
                            final now = DateTime.now();
                            setDialogState(() {
                              tempStart = now.subtract(const Duration(days: 6));
                              tempEnd = now;
                            });
                          },
                        ),
                        buildQuickDateChip(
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
                              _fetchSales(isRefresh: true);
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
                              _fetchSales(isRefresh: true);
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
            tooltip: "Date Filter",
            icon: const Icon(Icons.date_range_rounded, color: Colors.white),
            onPressed: _showDateFilter,
          ),

          IconButton(
            tooltip: "Status Filter",
            icon: const Icon(Icons.filter_list, color: Colors.white),
            onPressed: _showFilterSheet,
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
          if (kIsWeb)
            IconButton(
              tooltip: "Refresh",
              onPressed: _refreshScreen,

              icon: _isRefreshingFromAppBar
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.refresh_rounded, color: Colors.white),
            ),
        ],
      ),
      body: LayoutBuilder(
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

  Widget _buildQuickStats(bool isLargeScreen) {
    return Row(
      children: [
        Expanded(
          child: buildStatMiniCard(
            title: "Total Sales",
            value: "$_totalSales",
            icon: Icons.receipt_long_rounded,
            color: ColorTheme.color.warehouseBackgroundColor,
            isLargeScreen: isLargeScreen,
          ),
        ),

        const SizedBox(width: 12),

        Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: _showSalesAmountBreakdown,
            child: buildStatMiniCard(
              title: "Sales Amount",
              value: "₹${_totalSalesAmount.toStringAsFixed(2)}",
              icon: Icons.payments_rounded,
              color: Colors.green.shade700,
              isLargeScreen: isLargeScreen,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWeb() {
    final title = widget.customerName ?? customer["name"] ?? "Customer Sales";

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
                      isLargeScreen: true,
                      subtitle: "Track customer invoices and payments",
                    ),

                    const SizedBox(height: 12),

                    _buildQuickStats(true),
                  ],
                ),
              ),
            ],
          ),
        ),

        /// RIGHT PANEL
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
                      "Invoice History",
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
                        color: Colors.green.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: googleInterText(
                        "₹${_totalSalesAmount.toStringAsFixed(2)}",
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.green.shade700,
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

  void _showSalesAmountBreakdown() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(20),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              /// HANDLE
              Container(
                width: 50,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(20),
                ),
              ),

              const SizedBox(height: 20),

              Row(
                children: [
                  Icon(Icons.analytics_rounded, color: Colors.green.shade700),

                  const SizedBox(width: 10),

                  googleInterText(
                    "Sales Amount Breakdown",
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ],
              ),
              const SizedBox(height: 24),
              buildAmountTile(
                title: "Paid",
                amount: _paidAmount,
                color: Colors.green,
                icon: Icons.check_circle_rounded,
              ),
              const SizedBox(height: 12),
              buildAmountTile(
                title: "Unpaid",
                amount: _unpaidAmount,
                color: Colors.red,
                icon: Icons.cancel_rounded,
              ),
              const SizedBox(height: 12),
              buildAmountTile(
                title: "Partial",
                amount: _partialAmount,
                color: Colors.orange,
                icon: Icons.timelapse_rounded,
              ),

              const SizedBox(height: 24),

              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.account_balance_wallet_rounded,
                      color: Colors.green.shade700,
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: googleInterText(
                        "Total Active Sales",
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    googleInterText(
                      "₹${_totalSalesAmount.toStringAsFixed(2)}",
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.green.shade700,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              buildAmountTile(
                title: "Cancelled",
                amount: _cancelledSalesAmount,
                color: ColorTheme.color.deleteColor,
                icon: Icons.block_rounded,
              ),

              SizedBox(height: MediaQuery.of(context).padding.bottom),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMobile() {
    final title = widget.customerName ?? customer["name"] ?? "Customer Sales";

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
          child: Column(
            children: [
              buildHeaderSummary(
                title: title,
                isLargeScreen: false,
                subtitle: "Track customer invoices and payments",
              ),

              const SizedBox(height: 12),

              _buildQuickStats(false),
            ],
          ),
        ),

        _buildSearchAndFilter(),

        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
          child: Row(
            children: [
              googleInterText(
                "Invoice History",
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
                  color: Colors.green.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: googleInterText(
                  "₹${_totalSalesAmount.toStringAsFixed(2)}",
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.green.shade700,
                ),
              ),
            ],
          ),
        ),

        Expanded(child: _buildContent()),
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

                      setState(() {
                        _showSearchBar = false;
                        _searchQuery = "";
                      });

                      _fetchSales(isRefresh: true);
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

  Widget _buildContent() {
    if (_isLoading && _sales.isEmpty) {
      return const SkeletonScreen(
        itemCount: 6,
        showHeader: false,
        showTopSummary: false,
      );
    }

    if (_sales.isEmpty &&
        (_searchQuery.isNotEmpty || _selectedFilter != "All")) {
      return SingleChildScrollView(child: _buildNoSearchResult());
    }

    if (_sales.isEmpty) {
      return _buildEmptyState();
    }

    if (_isBodyRefreshing) {
      return const SkeletonScreen(itemCount: 5);
    }

    return RefreshIndicator(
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
              color: ColorTheme.color.warehouseBackgroundColor,
            ),
            const SizedBox(height: 20),
            googleInterText(
              'No Invoice yet',
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade700,
            ),
            const SizedBox(height: 8),
            googleInterText(
              'Customer invoices will appear here once they are created',
              fontSize: 14,
              color: Colors.grey.shade500,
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
              color: ColorTheme.color.warehouseBackgroundColor,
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
    if (_sales.isEmpty && !_isFetchingMore) {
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
