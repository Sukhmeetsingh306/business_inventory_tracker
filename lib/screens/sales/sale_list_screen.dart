// screens/sales/sales_list_screen.dart
import 'package:business_inventory_app/globals_variables.dart';
import 'package:business_inventory_app/utils/code/build_code.dart';
import 'package:business_inventory_app/utils/form/appTextButton_form.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../api/controllers/sales_controller_api.dart';
import '../../api/model/login_model_api.dart';
import '../../api/model/sales_model_api.dart';
import '../../utils/code/sales_fun_code.dart';
import '../../utils/code/screen/skeleton_screen.dart';
import '../../utils/fonts/google_fonts_utils.dart';
import '../../utils/theme/color/color_theme.dart';
import '../session/user_session.dart';
import 'add_new_sale.dart';
import 'invoice/invoice_pdf.dart';
import 'sale_dashboard_screen.dart';

class SalesListScreen extends StatefulWidget {
  final LoginModelApi user;
  final List<SaleModelApi> sales;
  final Map<String, dynamic>? summary;

  const SalesListScreen({
    super.key,
    required this.user,
    this.summary,
    this.sales = const [],
  });

  static String routeName(String companyName) => '/$companyName/sales/list';
  static String routePath(String companyName) => '/$companyName/sales/list';

  @override
  State<SalesListScreen> createState() => _SalesListScreenState();
}

class _SalesListScreenState extends State<SalesListScreen> {
  LoginModelApi? _user;

  final SalesControllersApi _salesController = SalesControllersApi();
  final ScrollController _scrollController = ScrollController();

  final TextEditingController _searchController = TextEditingController();

  List<SaleModelApi> _filteredSales = [];

  Map<String, dynamic>? _summary;

  List<SaleModelApi> _sales = [];
  bool _hasMore = true;
  bool _showSearchBar = false;
  bool _isRequestRunning = false;
  bool _isInitialLoading = true;
  bool _isLoadingMore = false;

  final Set<String> _loadedSaleIds = {};

  int _page = 1;
  int _lastNotifiedValue = -1;
  final int _limit = 20;

  String _filterStatus = 'All';
  String _filterPaymentStatus = 'All';
  String _selectedFilter = "None";

  @override
  void initState() {
    super.initState();

    _user = widget.user;
    _scrollController.addListener(_onScroll);
    _loadData();
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;

    final threshold = 200;

    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - threshold) {
      _loadSales();
    }
  }

  Future<void> _loadData() async {
    _user = UserSession.instance.value;
    _initialLoad();
  }

  Future<void> _initialLoad() async {
    setState(() {
      _isInitialLoading = true;
    });

    _page = 1;
    _hasMore = true;

    _loadedSaleIds.clear();

    _sales.clear();
    _filteredSales.clear();

    await _loadSummary();
    await _loadSales();

    if (mounted) {
      setState(() {
        _isInitialLoading = false;
      });
    }
  }

  Future<void> _loadSummary() async {
    try {
      final result = await _salesController.fetchSalesSummary(
        context: context,
        webUri: webUri,
      );

      if (!mounted) return;

      setState(() {
        _summary = result;
      });
    } catch (e) {
      debugPrint('Failed to load summary in list screen: $e');
    }
  }

  void _syncFilteredSales() {
    // 🔒 Guard: no base data yet
    if (_sales.isEmpty) {
      _filteredSales = [];
      return;
    }

    // 🔍 Search has priority
    if (_searchController.text.isNotEmpty) {
      _filterSales(_searchController.text);
      return;
    }

    // 🎯 Status / payment filters
    if (_filterStatus != 'All' || _filterPaymentStatus != 'All') {
      _filteredSales = _sales.where((sale) {
        final statusMatch = _filterStatus == 'All'
            ? true
            : sale.status == _filterStatus;

        final paymentMatch = _filterPaymentStatus == 'All'
            ? true
            : sale.paymentStatus == _filterPaymentStatus;

        return statusMatch && paymentMatch;
      }).toList();
      return;
    }

    // ✅ Default: mirror base list
    _filteredSales = List.from(_sales);
  }

  Future<void> _loadSales() async {
    if (_isRequestRunning || !_hasMore) return;

    _isRequestRunning = true;

    if (mounted && _sales.isNotEmpty) {
      setState(() {
        _isLoadingMore = true;
      });
    }

    try {
      final newSales = await _salesController.fetchSales(
        context: context,
        webUri: webUri,
        page: _page,
        limit: _limit,
        status: _filterStatus == 'All' ? null : _filterStatus,
        paymentStatus: _filterPaymentStatus == 'All'
            ? null
            : _filterPaymentStatus,
      );

      if (!mounted) return;

      final uniqueSales = newSales.where((sale) {
        final id = sale.id;

        if (id == null) return false;

        if (_loadedSaleIds.contains(id)) {
          return false;
        }

        _loadedSaleIds.add(id);

        return true;
      }).toList();

      setState(() {
        _sales.addAll(uniqueSales);

        _syncFilteredSales();

        if (newSales.length < _limit) {
          _hasMore = false;
        }

        _page++;
      });
    } catch (e) {
      debugPrint("Pagination error: $e");
    }

    if (mounted) {
      setState(() {
        _isLoadingMore = false;
      });
    }

    _isRequestRunning = false;
  }

  void _filterSales(String query) {
    final searchLower = query.toLowerCase();

    setState(() {
      if (query.isEmpty) {
        _syncFilteredSales();
      } else {
        _filteredSales = _sales.where((sale) {
          return (sale.invoiceNo ?? '').toLowerCase().contains(searchLower) ||
              sale.billedTo.toLowerCase().contains(searchLower) ||
              sale.grandTotal.toString().contains(searchLower);
        }).toList();
      }
    });
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Confirmed':
        return Colors.green;
      case 'Draft':
        return Colors.orange;
      case 'Cancelled':
        return Colors.red;
      case 'Returned':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  Color _getPaymentStatusColor(String paymentStatus) {
    switch (paymentStatus) {
      case 'Paid':
        return Colors.green;
      case 'Unpaid':
        return Colors.red;
      case 'Partial':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  Future<void> _refresh() async {
    _page = 1;
    _hasMore = true;

    _loadedSaleIds.clear();

    _sales.clear();
    _filteredSales.clear();

    await _initialLoad();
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

  Widget _buildMainContent() {
    return ValueListenableBuilder<int>(
      valueListenable: SalesNotifier.notifier,
      builder: (context, value, child) {
        /// only reload when notifier changes
        if (value != _lastNotifiedValue) {
          _lastNotifiedValue = value;

          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              _refresh(); // or _initialLoad()
            }
          });
        }

        return _buildScaffold();
      },
    );
  }

  Widget _buildScaffold() {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: AppBar(
        backgroundColor: ColorTheme.color.warehouseBackgroundColor,
        title: googleInterText(
          "Sales History",
          color: ColorTheme.color.textWhiteColor,
          fontWeight: FontWeight.w700,
          fontSize: 24,
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 6,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: _showFilterDialog,
          ),
          IconButton(icon: const Icon(Icons.refresh), onPressed: _refresh),
        ],
      ),
      body: _isInitialLoading
          ? buildDashboardSkeleton()
          : LayoutBuilder(
              builder: (context, constraints) {
                final bool isLargeScreen = constraints.maxWidth > 970;

                if (_sales.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.receipt_long,
                          size: 80,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 20),
                        googleInterText(
                          'No sales found',
                          fontSize: 20,
                          color: Colors.grey.shade600,
                        ),
                        const SizedBox(height: 10),
                        googleInterText(
                          'Create your first sale!',
                          fontSize: 16,
                          color: Colors.grey.shade500,
                        ),
                      ],
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: isLargeScreen
                      ? _buildWeb()
                      : _buildSalesListWithSearch(),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          if (kIsWeb) {
            context.go(
              AddNewSale.routeName(widget.user.companyName),
              extra: _user,
            );
          } else {
            final result = await context.push(
              AddNewSale.routeName(widget.user.companyName),
              extra: _user,
            );

            if (mounted && result == true) {
              _loadSales();
            }
          }
        },
        backgroundColor: ColorTheme.color.warehouseBackgroundColor,
        icon: const Icon(Icons.add, color: Colors.white),
        label: googleInterText('New Sale', fontSize: 16, color: Colors.white),
      ),
      floatingActionButtonLocation: MediaQuery.of(context).size.width > 970
          ? FloatingActionButtonLocation.startFloat
          : FloatingActionButtonLocation.endFloat,
    );
  }

  Widget _buildWeb() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: SingleChildScrollView(
              child: Column(
                children: [_buildSummarySection(), const SizedBox(height: 20)],
              ),
            ),
          ),
          Container(
            width: 2,
            margin: const EdgeInsets.symmetric(horizontal: 16),
            color: Colors.transparent,
          ),
          Expanded(flex: 6, child: _buildSalesListWithSearch()),
        ],
      ),
    );
  }

  Widget _buildFilterOption(String title, String value, VoidCallback onTap) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: googleInterTextLato(
        title,
        fontWeight: FontWeight.w500,
        fontSize: 16,
      ),
      trailing: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        transitionBuilder: (child, animation) =>
            ScaleTransition(scale: animation, child: child),
        child: _selectedFilter == value
            ? Icon(
                Icons.check,
                color: Colors.green.shade600,
                size: 22,
                key: ValueKey(value),
              )
            : const SizedBox.shrink(key: ValueKey("empty")),
      ),
      onTap: () {
        onTap();
        Navigator.pop(context);
      },
    );
  }

  void _showSalesFilterSheet() {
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
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  googleInterText(
                    "Filter Sales",
                    color: ColorTheme.color.warehouseBackgroundColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 22,
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _syncFilteredSales();
                        _selectedFilter = "None";
                      });
                      Navigator.pop(context);
                    },
                    child: googleInterText(
                      "Clear",
                      color: ColorTheme.color.lustRedColor,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),
              const Divider(height: 1),

              _buildFilterOption("Paid Sales", "Paid", () {
                setState(() {
                  _filteredSales = _sales
                      .where((s) => s.paymentStatus == "Paid")
                      .toList();
                  _selectedFilter = "Paid";
                });
              }),

              const Divider(height: 1),

              _buildFilterOption("Unpaid Sales", "Unpaid", () {
                setState(() {
                  _filteredSales = _sales
                      .where((s) => s.paymentStatus == "Unpaid")
                      .toList();
                  _selectedFilter = "Unpaid";
                });
              }),

              const Divider(height: 1),

              _buildFilterOption("Newest First", "Newest", () {
                setState(() {
                  _filteredSales.sort((a, b) {
                    final da = a.invoiceDate ?? DateTime(1970);
                    final db = b.invoiceDate ?? DateTime(1970);
                    return db.compareTo(da);
                  });
                  _selectedFilter = "Newest";
                });
              }),

              const Divider(height: 1),

              _buildFilterOption("Oldest First", "Oldest", () {
                setState(() {
                  _filteredSales.sort((a, b) {
                    final da = a.invoiceDate ?? DateTime(1970);
                    final db = b.invoiceDate ?? DateTime(1970);
                    return da.compareTo(db);
                  });
                  _selectedFilter = "Oldest";
                });
              }),

              const Divider(height: 1),

              _buildFilterOption("Amount: High → Low", "High-Low", () {
                setState(() {
                  _filteredSales.sort(
                    (a, b) => b.grandTotal.compareTo(a.grandTotal),
                  );
                  _selectedFilter = "High-Low";
                });
              }),

              const Divider(height: 1),

              _buildFilterOption("Amount: Low → High", "Low-High", () {
                setState(() {
                  _filteredSales.sort(
                    (a, b) => a.grandTotal.compareTo(b.grandTotal),
                  );
                  _selectedFilter = "Low-High";
                });
              }),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSalesListWithSearch() {
    final bool isFiltering =
        _searchController.text.isNotEmpty ||
        _filterStatus != 'All' ||
        _filterPaymentStatus != 'All';

    return Column(
      children: [
        /// 🔝 HEADER ROW
        Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Expanded(
                child: googleInterText(
                  'Sales',
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.filter_list, color: Colors.black87),
                onPressed: _showSalesFilterSheet, // Assuming this is defined
              ),
              IconButton(
                icon: Icon(
                  _showSearchBar ? Icons.search_off : Icons.search,
                  color: _showSearchBar
                      ? ColorTheme.color.warehouseBackgroundColor
                      : Colors.black87,
                ),
                onPressed: () {
                  setState(() => _showSearchBar = !_showSearchBar);
                },
              ),
            ],
          ),
        ),

        /// 🔥 UNIVERSAL ANIMATED SEARCH BAR
        // Removed the `if (_showSearchBar)` wrapper so the animation actually works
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
              autofocus: true,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: 'Search sale by invoice, customer, or amount...',
                suffixIcon: IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    _searchController.clear();
                    _filterSales('');
                    setState(() => _showSearchBar = false);
                  },
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onChanged: _filterSales,
            ),
          ),
          secondChild: const SizedBox(width: double.infinity),
        ),

        /// 🔥 LIST AREA
        Expanded(
          child: _filteredSales.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.receipt_long_outlined,
                        size: 80,
                        color: Colors.grey.shade400,
                      ),
                      const SizedBox(height: 16),
                      googleInterText(
                        'No sales found',
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade700,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        isFiltering
                            ? 'Try adjusting your search or filters'
                            : 'Record your first sale to see it here',
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(12),
                  itemCount: _filteredSales.length + (_hasMore ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == _filteredSales.length) {
                      if (_isLoadingMore) {
                        return const Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }

                      return const SizedBox(height: 40);
                    }

                    final sale = _filteredSales[index];
                    return _buildSaleCard(sale);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildSummarySection() {
    final summaryData = _summary ?? {};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        googleInterText(
          'Sales Summary',
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 280,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.5,
          ),
          itemCount: 4,
          itemBuilder: (context, index) {
            final items = [
              GestureDetector(
                onTap: () {
                  if (kIsWeb) {
                    context.go(
                      '/sales-Detail/${widget.user.companyName}/total-sales-detail',
                      extra: widget.user.toJson(),
                    );
                  } else {
                    context.push(
                      '/sales-Detail/${widget.user.companyName}/total-sales-detail',
                      extra: widget.user,
                    );
                  }
                },
                child: buildStatCard(
                  'Total Sales',
                  '${(summaryData['totalSales'] ?? 0) + (summaryData['cancelledSalesCount'] ?? 0)}',
                  Icons.receipt_long,
                  Colors.blue,
                ),
              ),
              InkWell(
                onTap: () {
                  if (kIsWeb) {
                    context.go(
                      '/sales-Detail/${widget.user.companyName}/total-revenue-summary',
                      extra: widget.user.toJson(),
                    );
                  } else {
                    context.push(
                      '/sales-Detail/${widget.user.companyName}/total-revenue-summary',
                      extra: widget.user,
                    );
                  }
                },
                child: buildStatCard(
                  'Total Revenue',
                  '₹${(summaryData['totalRevenue'] ?? 0).toStringAsFixed(2)}',
                  Icons.currency_rupee,
                  Colors.green,
                ),
              ),
              InkWell(
                onTap: () {
                  if (kIsWeb) {
                    context.go(
                      '/sales-Detail/${widget.user.companyName}/amount-due-summary',
                      extra: widget.user.toJson(),
                    );
                  } else {
                    context.push(
                      '/sales-Detail/${widget.user.companyName}/amount-due-summary',
                      extra: widget.user,
                    );
                  }
                },
                child: buildStatCard(
                  'Amount Due',
                  '₹${(summaryData['totalDue'] ?? 0).toStringAsFixed(2)}',
                  Icons.pending_actions,
                  Colors.orange,
                ),
              ),
              InkWell(
                onTap: () {
                  if (kIsWeb) {
                    context.go(
                      '/sales-Detail/${widget.user.companyName}/total-sold-detail',
                      extra: widget.user.toJson(),
                    );
                  } else {
                    context.push(
                      '/sales-Detail/${widget.user.companyName}/total-sold-detail',
                      extra: widget.user,
                    );
                  }
                },
                child: buildStatCard(
                  'Items Sold',
                  '${(summaryData['totalQuantitySold'] ?? 0).toStringAsFixed(0)}',
                  Icons.inventory_2,
                  Colors.purple,
                ),
              ),
            ];

            return items[index];
          },
        ),
      ],
    );
  }

  Widget _buildSaleCard(SaleModelApi sale) {
    return Card(
      margin: EdgeInsets.only(bottom: 16),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: () {
          final path = '/${widget.user.companyName}/sales/${sale.id}';

          if (kIsWeb) {
            // Do NOT pass objects on web
            context.go(path);
          } else {
            context.push(path, extra: {'user': widget.user, 'sale': sale});
          }
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Row with Print Button
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        googleInterText(
                          'Invoice #${sale.invoiceNo ?? "N/A"}',
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                        SizedBox(height: 4),
                        googleInterText(
                          sale.billedTo,
                          fontSize: 14,
                          color: Colors.grey.shade700,
                        ),
                      ],
                    ),
                  ),
                  Row(
                    children: [
                      IconButton(
                        icon: Icon(Icons.print, color: Colors.blue),
                        tooltip: 'Print Invoice',
                        onPressed: () async {
                          try {
                            // Show loading indicator
                            showDialog(
                              context: context,
                              barrierDismissible: false,
                              builder: (context) =>
                                  Center(child: CircularProgressIndicator()),
                            );

                            // Generate and print PDF
                            await InvoicePdfGenerator.generateAndPrintInvoice(
                              sale,
                            );

                            // Close loading indicator
                            if (context.mounted) Navigator.pop(context);
                          } catch (e) {
                            // Close loading indicator
                            if (context.mounted) Navigator.pop(context);

                            // Show error
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Error printing: $e'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          }
                        },
                      ),
                      SizedBox(width: 8),
                      // Status Badges
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: _getStatusColor(
                                sale.status,
                              ).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: _getStatusColor(sale.status),
                                width: 1.5,
                              ),
                            ),
                            child: googleInterText(
                              sale.status,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: _getStatusColor(sale.status),
                            ),
                          ),
                          SizedBox(height: 6),
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: _getPaymentStatusColor(
                                sale.paymentStatus,
                              ).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: _getPaymentStatusColor(
                                  sale.paymentStatus,
                                ),
                                width: 1.5,
                              ),
                            ),
                            child: googleInterText(
                              sale.status == "Cancelled"
                                  ? "Cancelled"
                                  : sale.paymentStatus,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: _getPaymentStatusColor(sale.paymentStatus),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),

              Divider(height: 24),

              // Details Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildInfoColumn(
                    'Date',
                    sale.invoiceDate != null
                        ? '${sale.invoiceDate!.day}/${sale.invoiceDate!.month}/${sale.invoiceDate!.year}'
                        : 'N/A',
                  ),
                  _buildInfoColumn('Items', '${sale.items.length}'),
                  _buildInfoColumn(
                    'Qty',
                    sale.totalQuantity.toStringAsFixed(1),
                  ),
                ],
              ),

              SizedBox(height: 12),

              // Amount Row
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.green.shade200),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        googleInterText(
                          'Grand Total',
                          fontSize: 12,
                          color: Colors.grey.shade700,
                        ),
                        googleInterText(
                          '₹${sale.grandTotal.toStringAsFixed(2)}',
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.green.shade700,
                        ),
                      ],
                    ),
                    if (sale.dueAmount > 0)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          googleInterText(
                            'Due Amount',
                            fontSize: 12,
                            color: Colors.red.shade700,
                          ),
                          googleInterText(
                            '₹${sale.dueAmount.toStringAsFixed(2)}',
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.red.shade700,
                          ),
                        ],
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

  Widget _buildInfoColumn(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        googleInterText(label, fontSize: 12, color: Colors.grey.shade600),
        SizedBox(height: 4),
        googleInterText(value, fontSize: 16, fontWeight: FontWeight.w600),
      ],
    );
  }

  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (context) {
        String tempStatus = _filterStatus;
        String tempPaymentStatus = _filterPaymentStatus;

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: googleInterText('Filter Sales'),
              content: SizedBox(
                width: MediaQuery.of(context).size.width > 970
                    ? MediaQuery.of(context).size.width * 0.3
                    : MediaQuery.of(context).size.width * 0.8,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: buildDropdownField(
                            name: 'Status',
                            hintText: 'All',
                            value: tempStatus,
                            items: const [
                              'All',
                              'Confirmed',
                              'Draft',
                              'Cancelled',
                              'Returned',
                            ],
                            onChanged: (value) {
                              setDialogState(() {
                                tempStatus = value!;
                              });
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: buildDropdownField(
                            name: 'Payment',
                            hintText: 'All',
                            value: tempPaymentStatus,
                            items: const [
                              'All',
                              'Paid',
                              'Unpaid',
                              'Partial',
                              'Pending',
                            ],
                            onChanged: (value) {
                              setDialogState(() {
                                tempPaymentStatus = value!;
                              });
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: AppTextButton(
                            gradientColors: [
                              ColorTheme.color.deleteColor,
                              ColorTheme.color.deleteColorDark,
                            ],
                            buttonText: 'Clear',
                            onPressed: () {
                              setDialogState(() {
                                tempStatus = 'All';
                                tempPaymentStatus = 'All';
                              });

                              // Also apply immediately
                              setState(() {
                                _filterStatus = 'All';
                                _filterPaymentStatus = 'All';
                              });

                              Navigator.pop(context);
                              _refresh();
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: AppTextButton(
                            buttonText: 'Cancel',
                            onPressed: () => Navigator.pop(context),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    AppTextButton(
                      buttonText: 'Apply',
                      onPressed: () {
                        setState(() {
                          _filterStatus = tempStatus;
                          _filterPaymentStatus = tempPaymentStatus;
                        });
                        Navigator.pop(context);
                        _refresh();
                      },
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }
}
