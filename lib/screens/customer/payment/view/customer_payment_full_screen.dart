import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../api/controllers/customer_controllers_api.dart';
import '../../../../api/model/login_model_api.dart';
import '../../../../globals_variables.dart';
import '../../../../utils/code/screen/skeleton_screen.dart';
import '../../../../utils/code/screen/stats_screen_code.dart';
import '../../../../utils/fonts/google_fonts_utils.dart';
import '../../../../utils/theme/color/color_theme.dart';
import '../invoice/settlement_invoice_preview_screen.dart';

class CustomerPaymentsFullScreen extends StatefulWidget {
  final String customerId;
  final LoginModelApi user;
  final String? customerName;

  const CustomerPaymentsFullScreen({
    super.key,
    required this.customerId,
    required this.user,
    this.customerName,
  });

  static String routeName(String companyName, String customerId) =>
      "/$companyName/customers/$customerId/payments";

  @override
  State<CustomerPaymentsFullScreen> createState() =>
      _CustomerPaymentsFullScreenState();
}

class _CustomerPaymentsFullScreenState
    extends State<CustomerPaymentsFullScreen> {
  final CustomerControllersApi _api = CustomerControllersApi();

  final ScrollController _scrollController = ScrollController();

  final TextEditingController _searchController = TextEditingController();

  List<dynamic> _payments = [];
  Map<String, dynamic> customer = {};

  int _page = 1;
  int _totalPayments = 0;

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

  double _totalReceivedAmount = 0;
  double _totalRefundedAmount = 0;
  double _netSettlementAmount = 0;

  Timer? _debounce;

  @override
  void initState() {
    super.initState();

    _fetchPayments();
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
      _fetchPayments();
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

        _fetchPayments(isRefresh: true);
      }
    });
  }

  Future<void> _fetchPayments({bool isRefresh = false}) async {
    if (_isFetchingMore) return;

    if (isRefresh) {
      setState(() {
        _isBodyRefreshing = true;
      });
      _page = 1;
      _payments.clear();
      _hasMore = true;
    }

    if (!_hasMore) return;

    if (mounted) {
      setState(() {
        if (_payments.isEmpty) {
          _isLoading = true;
        } else {
          _isFetchingMore = true;
        }
      });
    }

    try {
      final result = await _api.fetchCustomerPaymentsPaginated(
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
          _payments = result.payments;
        } else {
          _payments.addAll(result.payments);
        }
        _totalPayments = result.total;
        _totalReceivedAmount = result.totalReceivedAmount;
        _totalRefundedAmount = result.totalRefundedAmount;
        _netSettlementAmount = result.netSettlementAmount;
        _hasMore = result.payments.length == _limit;
        _page++;
        _isBodyRefreshing = false;
      });
    } catch (e) {
      debugPrint("Fetch payments error: $e");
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

    _fetchPayments(isRefresh: true);
  }

  Future<void> _refreshScreen() async {
    if (_isRefreshingFromAppBar) return;

    setState(() {
      _isRefreshingFromAppBar = true;
      _isBodyRefreshing = true;
    });

    try {
      _page = 1;

      _payments.clear();

      _hasMore = true;

      await _fetchPayments(isRefresh: true);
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
              if (date == null) {
                return "Select date";
              }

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
                            "Filter Payments by Date",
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

                              _fetchPayments(isRefresh: true);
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

                              _fetchPayments(isRefresh: true);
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

  void _openSettlementReceipt(Map<String, dynamic> payment) {
    final transactionType = payment["transactionType"];

    final referenceType = payment["referenceType"];

    String settlementType = "Receive Payment";

    if (transactionType == "refund") {
      settlementType = "Pay Customer";
    }
    // EXISTING CREDIT TYPES
    else if (transactionType == "store_credit" &&
        referenceType == "credit_added") {
      settlementType = "Credit Added";
    } else if (transactionType == "store_credit" &&
        referenceType == "credit_used") {
      settlementType = "Credit Used";
    }
    // EXISTING DUE
    else if (transactionType == "due" && referenceType == "due_added") {
      settlementType = "Due Added";
    }
    // NEW SALE EDIT TYPES
    else if (referenceType == "sale_edit_due") {
      settlementType = "Invoice Increased";
    } else if (referenceType == "sale_edit_payment") {
      settlementType = "Invoice Increased Paid";
    } else if (referenceType == "sale_edit_refund") {
      settlementType = "Invoice Refund";
    } else if (referenceType == "sale_edit_credit") {
      settlementType = "Invoice Credit Added";
    }
    final settlementData = {
      "customer": customer["customer"],
      "amount": (payment["totalAmount"] ?? 0).toDouble(),
      "paymentMethod": payment["paymentMethod"] ?? "N/A",
      "type": settlementType,
      "date": payment["createdAt"] ?? DateTime.now().toString(),
      "remainingDue": payment["remainingDueAfter"] ?? 0,
      "remainingCredit": payment["remainingCreditAfter"] ?? 0,
    };

    context.push(
      SettlementInvoicePreviewScreen.routeName(
        widget.user.companyName,
        widget.customerId,
      ),
      extra: {
        "settlement": settlementData,

        "user": {"companyName": widget.user.companyName},
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final title =
        widget.customerName ??
        customer["customer"]?["name"] ??
        "Customer Payments";

    return Scaffold(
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
              setState(() {
                _showSearchBar = !_showSearchBar;
              });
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
    final title =
        widget.customerName ??
        customer["customer"]?["name"] ??
        "Customer Payments";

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
                      subtitle: "Track customer settlements and refunds",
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
                      "Payment History",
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
                        color: Colors.teal.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: googleInterText(
                        "₹${_netSettlementAmount.toStringAsFixed(2)} Net",
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.teal.shade700,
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
    final title =
        widget.customerName ??
        customer["customer"]?["name"] ??
        "Customer Payments";

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
          child: Column(
            children: [
              buildHeaderSummary(
                title: title,
                isLargeScreen: false,
                subtitle: "Track customer settlements and refunds",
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
                "Payment History",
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
                  color: Colors.teal.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: googleInterText(
                  "₹${_netSettlementAmount.toStringAsFixed(2)} Net",
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.teal.shade700,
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
                title: "Total Payments",
                value: "$_totalPayments",
                icon: Icons.payments_rounded,
                color: Colors.teal.shade600,
                isLargeScreen: isLargeScreen,
              ),
            ),

            const SizedBox(width: 12),

            Expanded(
              child: buildStatMiniCard(
                title: "Received",
                value: "₹${_totalReceivedAmount.toStringAsFixed(2)}",
                icon: Icons.arrow_downward_rounded,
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
                title: "Refunded",
                value: "₹${_totalRefundedAmount.toStringAsFixed(2)}",
                icon: Icons.undo_rounded,
                color: Colors.red.shade700,
                isLargeScreen: isLargeScreen,
              ),
            ),

            const SizedBox(width: 12),

            Expanded(
              child: buildStatMiniCard(
                title: "Net Settlement",
                value: "₹${_netSettlementAmount.toStringAsFixed(2)}",
                icon: Icons.account_balance_wallet_rounded,
                color: (_netSettlementAmount < 0)
                    ? Colors.red.shade700
                    : Colors.blue.shade700,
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
                  hintText: 'Search payment by method, amount or type...',
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      _searchController.clear();

                      setState(() {
                        _showSearchBar = false;

                        _searchQuery = "";
                      });

                      _fetchPayments(isRefresh: true);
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
    if (_isLoading && _payments.isEmpty) {
      return const SkeletonScreen(
        itemCount: 6,
        showHeader: false,
        showTopSummary: false,
      );
    }

    if (_payments.isEmpty && (_searchQuery.isNotEmpty || _startDate != null)) {
      return SingleChildScrollView(child: _buildNoSearchResult());
    }

    if (_payments.isEmpty) {
      return _buildEmptyState();
    }

    if (_isBodyRefreshing) {
      return const SkeletonScreen(itemCount: 5);
    }

    return RefreshIndicator(
      onRefresh: () => _fetchPayments(isRefresh: true),
      child: ListView.builder(
        controller: _scrollController,
        itemCount: _payments.length + 1,
        itemBuilder: (context, index) {
          if (index == _payments.length) {
            return _buildLoader();
          }

          final payment = _payments[index];

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _buildPaymentTile(payment),
          );
        },
      ),
    );
  }

  Widget _buildPaymentTile(Map<String, dynamic> payment) {
    final amount = (payment["totalAmount"] ?? 0).toDouble();

    final method =
        payment["paymentMethod"]?.toString().toUpperCase() ?? "UNKNOWN";

    final transactionType = payment["transactionType"];
    final referenceType = payment["referenceType"];
    final isSaleEditDue = referenceType == "sale_edit_due";
    final isSaleEditPayment = referenceType == "sale_edit_payment";
    final isSaleEditRefund = referenceType == "sale_edit_refund";
    final isSaleEditCredit = referenceType == "sale_edit_credit";
    final isRefund = transactionType == "refund" || isSaleEditRefund;
    final isCreditUsed =
        transactionType == "store_credit" && referenceType == "credit_used";
    final isCreditAdded =
        transactionType == "store_credit" && referenceType == "credit_added";
    final isDueAdded =
        (transactionType == "due" && referenceType == "due_added") ||
        isSaleEditDue;

    final tileColor = isSaleEditCredit
        ? Colors.deepPurple
        : isSaleEditRefund
        ? Colors.red
        : isSaleEditDue
        ? Colors.orange
        : isSaleEditPayment
        ? Colors.green
        : isCreditUsed || isCreditAdded
        ? Colors.deepPurple
        : isRefund
        ? Colors.red
        : isDueAdded
        ? Colors.orange
        : Colors.teal;

    final tileIcon = isSaleEditCredit
        ? Icons.account_balance_wallet_outlined
        : isSaleEditRefund
        ? Icons.undo_rounded
        : isSaleEditDue
        ? Icons.trending_up_rounded
        : isSaleEditPayment
        ? Icons.payments_rounded
        : isCreditUsed || isCreditAdded
        ? Icons.account_balance_wallet_outlined
        : isRefund
        ? Icons.undo
        : isDueAdded
        ? Icons.add_card
        : Icons.payments_outlined;

    final title = isSaleEditDue
        ? "Invoice Increased"
        : isSaleEditPayment
        ? "Invoice Increased Paid"
        : isSaleEditRefund
        ? "Invoice Refund"
        : isSaleEditCredit
        ? "Invoice Credit Added"
        : isCreditUsed
        ? "Store Credit Used"
        : isCreditAdded
        ? "Store Credit Added"
        : isRefund
        ? "Refund Refunded"
        : isDueAdded
        ? "Due Added"
        : "Payment Received";

    final badge = isSaleEditDue
        ? "EDIT DUE"
        : isSaleEditPayment
        ? "EDIT PAYMENT"
        : isSaleEditRefund
        ? "EDIT REFUND"
        : isSaleEditCredit
        ? "EDIT CREDIT"
        : isCreditUsed
        ? "CREDIT USED"
        : isCreditAdded
        ? "CREDIT ADDED"
        : isRefund
        ? "REFUND"
        : isDueAdded
        ? "DUE ADDED"
        : "PAYMENT";

    final statusText = isSaleEditDue
        ? "Due Increased"
        : isSaleEditPayment
        ? "Paid"
        : isSaleEditRefund
        ? "Refunded"
        : isSaleEditCredit
        ? "Credit Added"
        : isCreditUsed
        ? "Credit Used"
        : isCreditAdded
        ? "Credit Added"
        : isRefund
        ? "Refunded"
        : isDueAdded
        ? "Due Increased"
        : "Received";

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        _openSettlementReceipt(payment);
      },
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: tileColor.withAlpha(26),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(tileIcon, color: tileColor.shade600),
              ),

              const SizedBox(width: 16),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    googleInterText(
                      title,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),

                    const SizedBox(height: 4),

                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.tag,
                              size: 12,
                              color: Colors.grey.shade600,
                            ),

                            const SizedBox(width: 4),

                            googleInterText(
                              method,
                              fontSize: 13,
                              color: Colors.grey.shade600,
                              fontWeight: FontWeight.w600,
                            ),
                          ],
                        ),

                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: tileColor.withAlpha(26),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: googleInterText(
                            badge,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: tileColor.shade700,
                          ),
                        ),

                        if (payment["createdAt"] != null)
                          googleInterText(
                            _formatDate(payment["createdAt"]),
                            fontSize: 13,
                            color: Colors.grey.shade600,
                          ),
                      ],
                    ),
                  ],
                ),
              ),

              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  googleInterText(
                    '₹${amount.toStringAsFixed(2)}',
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: tileColor.shade700,
                  ),

                  const SizedBox(height: 4),

                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: tileColor.withAlpha(26),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: tileColor.shade600),
                    ),
                    child: googleInterText(
                      statusText,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: tileColor.shade700,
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
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search_off_rounded,
              size: 72,
              color: Colors.teal.shade600,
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
                backgroundColor: Colors.teal.shade600,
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

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.payments_outlined,
              size: 76,
              color: Colors.grey.shade400,
            ),

            const SizedBox(height: 20),

            googleInterText(
              'No payments yet',
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade700,
            ),

            const SizedBox(height: 8),

            googleInterText(
              'Customer settlements and refunds will appear here once payments are recorded',
              fontSize: 14,
              color: Colors.grey.shade500,
              textAlign: TextAlign.center,
            ),
          ],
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
                'All payments loaded',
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
              valueColor: AlwaysStoppedAnimation<Color>(Colors.teal.shade600),
            ),
          ),

          const SizedBox(height: 16),

          googleInterText(
            'Loading more payments...',
            fontSize: 14,
            color: Colors.grey.shade600,
          ),
        ],
      ),
    );
  }

  String _formatDate(String dateString) {
    final date = DateTime.tryParse(dateString) ?? DateTime.now();

    return "${date.day}/${date.month}/${date.year}";
  }
}
