import 'package:business_inventory_app/api/model/login_model_api.dart';
import 'package:business_inventory_app/screens/sales/sale_dashboard_screen.dart';
import 'package:business_inventory_app/utils/code/build_code.dart';
import 'package:business_inventory_app/utils/code/sales_fun_code.dart';
import 'package:business_inventory_app/utils/form/textForm_form.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../session/user_session.dart';
import '../../../api/controllers/sales_controller_api.dart';
import '../../../api/model/sales_model_api.dart';
import '../../../globals_variables.dart';
import '../../../utils/code/reuseable_sale_code.dart';
import '../../../utils/code/screen/skeleton_screen.dart';
import '../../../utils/fonts/google_fonts_utils.dart';
import '../../../utils/form/appTextButton_form.dart';
import '../../../utils/theme/color/color_theme.dart';

enum SalesFilter { all, confirmed, cancelled }

class TotalSalesSummary extends StatefulWidget {
  const TotalSalesSummary({super.key, required this.user});
  final LoginModelApi user;

  static String routeName(String companyName) =>
      "/sales-Detail/$companyName/total-sales-detail";

  @override
  State<TotalSalesSummary> createState() => _TotalSalesSummaryState();
}

class _TotalSalesSummaryState extends State<TotalSalesSummary> {
  final SalesControllersApi _salesController = SalesControllersApi();
  SalesFilter _currentFilter = SalesFilter.all;
  final ScrollController _scrollController = ScrollController();

  final TextEditingController _searchController = TextEditingController();

  bool _isLoading = true;
  int lastNotifiedValue = -1;

  Map<String, dynamic>? _summary;
  List<SaleModelApi> recentSalesS = [];
  List<SaleModelApi> _sales = [];
  List<SaleModelApi> _filteredSales = [];

  final Set<String> _loadedSaleIds = {};

  bool _hasMore = true;
  bool _isRequestRunning = false;
  bool _isLoadingMore = false;

  int _page = 1;
  final int _limit = 20;

  String _statusFilter = "All";
  String _paymentFilter = "All";
  String _searchQuery = "";
  String? errorMessage;

  @override
  void initState() {
    super.initState();

    _scrollController.addListener(_onScroll);

    _initialLoad();
  }

  void _applyFilters() {
    List<SaleModelApi> filtered = List.from(_sales);

    /// ✅ CARD FILTER (Confirmed / Cancelled)
    if (_currentFilter == SalesFilter.confirmed) {
      filtered = filtered.where((sale) {
        return sale.status == "Confirmed";
      }).toList();
    }

    if (_currentFilter == SalesFilter.cancelled) {
      filtered = filtered.where((sale) {
        return sale.status == "Cancelled";
      }).toList();
    }

    /// ✅ STATUS DROPDOWN FILTER
    if (_statusFilter != "All") {
      filtered = filtered.where((sale) {
        return sale.status == _statusFilter;
      }).toList();
    }

    /// ✅ PAYMENT FILTER
    if (_paymentFilter != "All") {
      filtered = filtered.where((sale) {
        return sale.paymentStatus == _paymentFilter;
      }).toList();
    }

    /// ✅ SEARCH FILTER
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();

      filtered = filtered.where((sale) {
        return (sale.invoiceNo ?? "").toLowerCase().contains(query) ||
            sale.billedTo.toLowerCase().contains(query) ||
            sale.grandTotal.toString().contains(query);
      }).toList();
    }

    _filteredSales = filtered;
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;

    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _loadSales();
    }
  }

  Future<void> _initialLoad() async {
    _page = 1;
    _hasMore = true;
    _loadedSaleIds.clear();
    _sales.clear();

    await Future.wait([_loadSales(), _loadDashboardData()]);
  }

  Future<void> _loadSales() async {
    if (_isRequestRunning || !_hasMore) return;

    _isRequestRunning = true;

    if (mounted) {
      setState(() {
        if (_sales.isNotEmpty) {
          _isLoadingMore = true;
        }
      });
    }

    try {
      final newSales = await _salesController.fetchSales(
        context: context,
        webUri: webUri,
        page: _page,
        limit: _limit,
      );

      if (!mounted) return;

      final uniqueSales = newSales.where((sale) {
        final id = sale.id;

        if (id == null) return false;

        if (_loadedSaleIds.contains(id)) return false;

        _loadedSaleIds.add(id);

        return true;
      }).toList();

      setState(() {
        _sales.addAll(uniqueSales);

        _applyFilters();

        if (newSales.length < _limit) {
          _hasMore = false;
        }

        _page++;
      });
    } catch (e) {
      debugPrint("Load sales error: $e");

      if (!mounted) return;

      setState(() {
        errorMessage = e.toString();
      });

      if (e.toString().contains('SESSION_EXPIRED')) {
        return;
      }
    }
    if (mounted) {
      setState(() {
        _isLoadingMore = false;
      });
    }

    _isRequestRunning = false;
  }

  Future<void> _loadDashboardData() async {
    setState(() => _isLoading = true);

    try {
      final summary = await _salesController.fetchSalesSummary(
        context: context,
        webUri: webUri,
      );

      final recentSales = await _salesController.fetchSales(
        context: context,
        webUri: webUri,
        limit: 10,
      );

      if (!mounted) return;

      setState(() {
        _summary = summary;
        recentSalesS = recentSales;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading dashboard: $e');

      if (!mounted) return;

      setState(() {
        _isLoading = false;
        errorMessage = e.toString();
      });

      if (e.toString().contains('SESSION_EXPIRED')) {
        return;
      }
    }
  }

  Widget _buildSalesList() {
    if (_isLoading && _filteredSales.isEmpty) {
      return const SkeletonScreen(
        itemCount: 8,
        showHeader: false,
        showTopSummary: false,
      );
    }

    if (_filteredSales.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Center(child: Text("No sales found")),
      );
    }

    return ListView.builder(
      controller: _scrollController,
      physics: const BouncingScrollPhysics(),
      itemCount: _filteredSales.length + 1,

      itemBuilder: (context, index) {
        if (index == _filteredSales.length) {
          if (_isLoadingMore) {
            return const Padding(
              padding: EdgeInsets.all(20),
              child: Center(child: CircularProgressIndicator()),
            );
          }

          return const SizedBox(height: 40);
        }

        final sale = _filteredSales[index];

        return buildSaleCard(context: context, sale: sale, user: widget.user);
      },
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _showFilterSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        String tempStatus = _statusFilter;
        String tempPayment = _paymentFilter;

        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  googleInterText(
                    "Filter Sales Detail",
                    color: ColorTheme.color.warehouseBackgroundColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 25,
                  ),
                  const SizedBox(height: 8),
                  const Divider(height: 1, thickness: 1),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: buildDropdownField(
                          name: 'Sales',
                          hintText: 'All',
                          value: tempStatus,
                          items: const [
                            "All",
                            "Confirmed",
                            "Cancelled",
                            "Draft",
                            "Returned",
                          ],
                          onChanged: (value) {
                            setModalState(() {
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
                          value: _paymentFilter,
                          items: ["All", "Paid", "Partial", "Unpaid"],
                          onChanged: (value) {
                            setModalState(() {
                              tempPayment = value!;
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  AppTextButton(
                    buttonText: 'Apply',
                    onPressed: () {
                      setState(() {
                        _statusFilter = tempStatus;
                        _paymentFilter = tempPayment;
                      });

                      _applyFilters();

                      Navigator.pop(context);
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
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

        return ValueListenableBuilder(
          valueListenable: SalesNotifier.notifier,
          builder: (_, value, ___) {
            if (value != lastNotifiedValue) {
              lastNotifiedValue = value;
            }

            return _buildBody();
          },
        );
      },
    );
  }

  Widget _buildBody() {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: AppBar(
        backgroundColor: ColorTheme.color.warehouseBackgroundColor,
        title: googleInterText(
          "Sales Dashboard",
          color: ColorTheme.color.textWhiteColor,
          fontWeight: FontWeight.w700,
          fontSize: 24,
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 6,
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: "Refresh",
            icon: const Icon(Icons.refresh),
            onPressed: _initialLoad,
          ),
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: _showFilterSheet,
          ),
        ],
      ),
      body: _isLoading
          ? buildDashboardSkeleton()
          : LayoutBuilder(
              builder: (context, constraints) {
                final bool isLargeScreen = constraints.maxWidth > 970;
                return RefreshIndicator(
                  onRefresh: _initialLoad,
                  child: isLargeScreen
                      ? _buildWeb(isLargeScreen)
                      : _buildMobile(isLargeScreen),
                );
              },
            ),
    );
  }

  Widget _buildWeb(bool isLargeScreen) {
    return Padding(
      padding: const EdgeInsets.all(18.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: SingleChildScrollView(
              child: Column(
                children: [
                  if (_summary != null) ...[
                    _buildSummarySection(),
                    const SizedBox(height: 20),
                  ],
                ],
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
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: googleInterText(
                    'Sales',
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                textFormField(
                  _searchController,
                  hintText: "Search sales...",
                  (val) {
                    return null;
                  },
                  onChanged: (value) {
                    _searchQuery = value;
                    _applyFilters();
                  },
                ),
                const SizedBox(height: 10),
                Expanded(child: _buildSalesList()),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobile(bool isLargeScreen) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_summary != null) ...[_buildSummarySection()],
          const Divider(),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: googleInterText(
              'Sales',
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          textFormField(
            _searchController,
            hintText: "Search sales...",
            (val) {
              return null;
            },
            onChanged: (value) {
              _searchQuery = value;
              _applyFilters();
            },
          ),
          const SizedBox(height: 10),
          Expanded(child: _buildSalesList()),
        ],
      ),
    );
  }

  Widget _buildSummarySection() {
    final summaryData = _summary ?? {};

    final int totalSales = (summaryData['totalSales'] ?? 0).toInt();
    final int cancelledSales = (summaryData['cancelledSalesCount'] ?? 0)
        .toInt();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        googleInterText(
          'Sales Summary',
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),

        const SizedBox(height: 12),

        GridView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 280,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.5,
          ),
          children: [
            /// CONFIRMED SALES CARD
            GestureDetector(
              onTap: () {
                setState(() {
                  _currentFilter = _currentFilter == SalesFilter.confirmed
                      ? SalesFilter.all
                      : SalesFilter.confirmed;
                });

                _applyFilters();
              },
              child: buildStatCard(
                'Confirmed Sales',
                '$totalSales',
                Icons.check_circle,
                _currentFilter == SalesFilter.confirmed
                    ? Colors.green.shade900
                    : Colors.green,
              ),
            ),

            /// CANCELLED SALES CARD
            GestureDetector(
              onTap: () {
                setState(() {
                  _currentFilter = _currentFilter == SalesFilter.cancelled
                      ? SalesFilter.all
                      : SalesFilter.cancelled;
                });

                _applyFilters();
              },

              child: buildStatCard(
                'Cancelled Sales',
                '$cancelledSales',
                Icons.cancel,
                _currentFilter == SalesFilter.cancelled
                    ? Colors.red.shade900
                    : Colors.red,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
