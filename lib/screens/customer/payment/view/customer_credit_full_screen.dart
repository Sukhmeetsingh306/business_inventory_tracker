import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../api/controllers/customer_controllers_api.dart';
import '../../../../api/model/login_model_api.dart';
import '../../../../globals_variables.dart';
import '../../../../utils/code/screen/skeleton_screen.dart';
import '../../../../utils/code/screen/stats_screen_code.dart';
import '../../../../utils/fonts/google_fonts_utils.dart';
import '../../../../utils/routes/navigation_helper.dart';
import '../../../../utils/theme/color/color_theme.dart';

class CustomerCreditsFullScreen extends StatefulWidget {
  final String customerId;
  final LoginModelApi user;
  final String? customerName;

  const CustomerCreditsFullScreen({
    super.key,
    required this.customerId,
    required this.user,
    this.customerName,
  });

  static String routeName(String companyName, String customerId) =>
      "/$companyName/customers/$customerId/credits";

  @override
  State<CustomerCreditsFullScreen> createState() =>
      _CustomerCreditsFullScreenState();
}

class _CustomerCreditsFullScreenState extends State<CustomerCreditsFullScreen> {
  final CustomerControllersApi _api = CustomerControllersApi();

  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  List<dynamic> _credits = [];
  Map<String, dynamic> customer = {};

  int _page = 1;
  int _totalCredits = 0;

  final int _limit = 15;

  bool _isLoading = true;
  bool _isFetchingMore = false;
  bool _hasMore = true;
  bool _showSearchBar = false;
  bool _isBodyRefreshing = false;
  bool _isRefreshingFromAppBar = false;

  String _searchQuery = "";

  String? _startDate;
  String? _endDate;

  double _totalCreditAmount = 0;
  double _remainingCreditAmount = 0;
  double _usedCreditAmount = 0;

  Timer? _debounce;

  @override
  void initState() {
    super.initState();

    _fetchCredits();
    _fetchCustomerName();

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
      _fetchCredits();
    }
  }

  Future<void> _fetchCustomerName() async {
    try {
      final data = await _api.getCustomerAccount(
        context: context,
        customerId: widget.customerId,
        webUri: webUri,
      );

      if (!mounted) return;

      setState(() {
        customer = data ?? {};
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

        _fetchCredits(isRefresh: true);
      }
    });
  }

  Future<void> _fetchCredits({bool isRefresh = false}) async {
    if (_isFetchingMore) return;

    if (isRefresh) {
      setState(() {
        _isBodyRefreshing = true;
      });
      _page = 1;
      _credits.clear();
      _hasMore = true;
    }

    if (!_hasMore) return;

    if (mounted) {
      setState(() {
        if (_credits.isEmpty) {
          _isLoading = true;
        } else {
          _isFetchingMore = true;
        }
      });
    }

    try {
      final result = await _api.fetchCustomerCreditsPaginated(
        context: context,
        customerId: widget.customerId,
        webUri: webUri,
        page: _page,
        limit: _limit,
        search: _searchQuery,
        startDate: _startDate,
        endDate: _endDate,
      );

      if (!mounted) return;

      setState(() {
        if (isRefresh) {
          _credits = result.credits;
        } else {
          _credits.addAll(result.credits);
        }
        _totalCredits = result.total;
        _totalCreditAmount = result.totalCreditAmount;
        _remainingCreditAmount = result.totalRemainingAmount;
        _usedCreditAmount = result.totalUsedAmount;
        _hasMore = result.credits.length == _limit;
        _page++;
        _isBodyRefreshing = false;
      });
    } catch (e) {
      debugPrint("Fetch credits error: $e");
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

      _startDate = null;
      _endDate = null;

      _searchController.clear();
    });

    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }

    _fetchCredits(isRefresh: true);
  }

  Future<void> _refreshScreen() async {
    if (_isRefreshingFromAppBar) return;

    setState(() {
      _isRefreshingFromAppBar = true;
      _isBodyRefreshing = true;
    });

    try {
      _page = 1;

      _credits.clear();

      _hasMore = true;

      await _fetchCredits(isRefresh: true);
    } finally {
      if (mounted) {
        setState(() {
          _isRefreshingFromAppBar = false;
          _isBodyRefreshing = false;
        });
      }
    }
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
                            "Filter Credits by Date",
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

                    buildDateFieldTile(
                      label: "Start Date",
                      value: formatDate(tempStart),
                      icon: Icons.calendar_month_rounded,
                      onTap: pickStartDate,
                    ),

                    const SizedBox(height: 12),

                    buildDateFieldTile(
                      label: "End Date",
                      value: formatDate(tempEnd),
                      icon: Icons.event_rounded,
                      onTap: pickEndDate,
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

                              _fetchCredits(isRefresh: true);
                            },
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

                              _fetchCredits(isRefresh: true);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color.fromRGBO(
                                2,
                                70,
                                166,
                                1,
                              ),
                              foregroundColor: Colors.white,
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
    final title = widget.customerName ?? customer["name"] ?? "Customer Credits";

    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: ColorTheme.color.warehouseBackgroundColor,
        elevation: 6,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
        title: googleInterText(
          title,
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
            icon: Icon(
              _showSearchBar ? Icons.search_off : Icons.search,
              color: Colors.white,
            ),
            onPressed: () {
              setState(() => _showSearchBar = !_showSearchBar);
            },
          ),

          if (NavigationHelper.isDesktopWeb(context))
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
          final isLargeScreen = constraints.maxWidth > 900;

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
    final title = widget.customerName ?? customer["name"] ?? "Customer Credits";

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
                      subtitle: "Track customer credits and usage",
                    ),

                    const SizedBox(height: 12),

                    _buildQuickStats(true),
                  ],
                ),
              ),
            ],
          ),
        ),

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
                      "Credit History",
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
                        color: Colors.purple.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: googleInterText(
                        "₹${_remainingCreditAmount.toStringAsFixed(2)} Remaining",
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.purple.shade700,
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

  Widget _buildMobile() {
    final title = widget.customerName ?? customer["name"] ?? "Customer Credits";

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
          child: Column(
            children: [
              buildHeaderSummary(
                title: title,
                isLargeScreen: false,
                subtitle: "Track customer credits and usage",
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
                "Credit History",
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
                  color: Colors.purple.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: googleInterText(
                  "₹${_remainingCreditAmount.toStringAsFixed(2)} Remaining",
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.purple.shade700,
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
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: buildStatMiniCard(
                title: "Total Credits",
                value: "$_totalCredits",
                icon: Icons.account_balance_wallet,
                color: ColorTheme.color.creditColor,
                isLargeScreen: isLargeScreen,
              ),
            ),

            const SizedBox(width: 12),

            Expanded(
              child: buildStatMiniCard(
                title: "Total Amount",
                value: "₹${_totalCreditAmount.toStringAsFixed(2)}",
                icon: Icons.payments_rounded,
                color: Colors.green.shade700,
                isLargeScreen: isLargeScreen,
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        Row(
          children: [
            Expanded(
              child: buildStatMiniCard(
                title: "Remaining",
                value: "₹${_remainingCreditAmount.toStringAsFixed(2)}",
                icon: Icons.savings_rounded,
                color: Colors.blue.shade700,
                isLargeScreen: isLargeScreen,
              ),
            ),

            const SizedBox(width: 12),

            Expanded(
              child: buildStatMiniCard(
                title: "Used",
                value: "₹${_usedCreditAmount.toStringAsFixed(2)}",
                icon: Icons.trending_down_rounded,
                color: Colors.orange.shade700,
                isLargeScreen: isLargeScreen,
              ),
            ),
          ],
        ),
      ],
    );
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
                  hintText: 'Search credit by amount or date...',
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      _searchController.clear();

                      setState(() {
                        _showSearchBar = false;
                        _searchQuery = "";
                      });

                      _fetchCredits(isRefresh: true);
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

  Widget _buildContent() {
    if (_isLoading && _credits.isEmpty) {
      return const SkeletonScreen(
        itemCount: 6,
        showHeader: false,
        showTopSummary: false,
      );
    }

    if (_credits.isEmpty && (_searchQuery.isNotEmpty || _startDate != null)) {
      return SingleChildScrollView(child: _buildNoSearchResult());
    }

    if (_credits.isEmpty) {
      return _buildEmptyState();
    }
    if (_isBodyRefreshing) {
      return const SkeletonScreen(itemCount: 5);
    }

    return RefreshIndicator(
      onRefresh: () => _fetchCredits(isRefresh: true),
      child: ListView.builder(
        controller: _scrollController,
        itemCount: _credits.length + 1,
        itemBuilder: (context, index) {
          if (index == _credits.length) {
            return _buildLoader();
          }

          final credit = _credits[index];

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _buildCreditTile(credit),
          );
        },
      ),
    );
  }

  Widget _buildCreditTile(Map<String, dynamic> credit) {
    final creditAmount = (credit["creditAmount"] ?? 0).toDouble();

    final remainingAmount = (credit["remainingAmount"] ?? 0).toDouble();

    final usedAmount = creditAmount - remainingAmount;

    final isUsed = remainingAmount <= 0;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {},
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.purple.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.account_balance_wallet,
                  color: Colors.purple.shade600,
                ),
              ),

              const SizedBox(width: 16),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    googleInterText(
                      credit["type"] ?? "Credit Added",
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),

                    const SizedBox(height: 4),

                    googleInterText(
                      credit["createdAt"] != null
                          ? _formatDate(DateTime.parse(credit["createdAt"]))
                          : "System Adjustment",
                      fontSize: 13,
                      color: Colors.grey.shade600,
                    ),

                    const SizedBox(height: 6),

                    googleInterText(
                      "Used: ₹${usedAmount.toStringAsFixed(2)}",
                      fontSize: 12,
                      color: Colors.orange.shade700,
                    ),

                    googleInterText(
                      "Remaining: ₹${remainingAmount.toStringAsFixed(2)}",
                      fontSize: 12,
                      color: Colors.green.shade700,
                    ),
                  ],
                ),
              ),

              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  googleInterText(
                    '₹${creditAmount.toStringAsFixed(2)}',
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.purple.shade700,
                  ),

                  const SizedBox(height: 8),

                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: isUsed
                          ? Colors.grey.withOpacity(0.1)
                          : Colors.green.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isUsed ? Colors.grey : Colors.green,
                      ),
                    ),
                    child: googleInterText(
                      isUsed ? "Used" : "Active",
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: isUsed
                          ? Colors.grey.shade700
                          : Colors.green.shade700,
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

  Widget _buildNoSearchResult() {
    return SafeArea(
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.6,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.search_off_rounded,
                    size: 72,
                    color: ColorTheme.color.creditColor,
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
                      backgroundColor: ColorTheme.color.creditColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return SafeArea(
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.6,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.account_balance_wallet_outlined,
                    size: 76,
                    color: Colors.grey.shade400,
                  ),

                  const SizedBox(height: 20),

                  googleInterText(
                    'No credits yet',
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey.shade700,
                  ),

                  const SizedBox(height: 8),

                  googleInterText(
                    'Customer credits will appear here once returns or adjustments are created',
                    fontSize: 14,
                    color: Colors.grey.shade500,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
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
              Icon(Icons.verified, color: Colors.green.shade500, size: 18),

              const SizedBox(width: 8),

              googleInterText(
                'All credits loaded',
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
              valueColor: AlwaysStoppedAnimation<Color>(
                ColorTheme.color.creditColor,
              ),
            ),
          ),

          const SizedBox(height: 16),

          googleInterText(
            'Loading more credits...',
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
