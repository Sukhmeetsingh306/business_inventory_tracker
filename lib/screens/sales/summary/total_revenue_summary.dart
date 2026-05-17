import 'package:business_inventory_app/api/model/login_model_api.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../session/user_session.dart';
import '../../../api/controllers/sales_controller_api.dart';
import '../../../api/model/sales_model_api.dart';
import '../../../globals_variables.dart';
import '../../../utils/code/reuseable_sale_code.dart';
import '../../../utils/code/sales_fun_code.dart';
import '../../../utils/code/screen/skeleton_screen.dart';
import '../../../utils/fonts/google_fonts_utils.dart';
import '../../../utils/form/textForm_form.dart';
import '../../../utils/theme/color/color_theme.dart';
import '../sale_dashboard_screen.dart';

class TotalRevenueSummary extends StatefulWidget {
  final LoginModelApi user;
  const TotalRevenueSummary({super.key, required this.user});

  static String routeName(String companyName) =>
      "/sales-Detail/$companyName/total-revenue-summary";

  @override
  State<TotalRevenueSummary> createState() => _TotalRevenueSummaryState();
}

class _TotalRevenueSummaryState extends State<TotalRevenueSummary> {
  final SalesControllersApi _salesController = SalesControllersApi();
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  int lastNotifiedValue = -1;

  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _isRequestRunning = false;
  bool _hasMore = true;

  Map<String, dynamic>? _summary;
  List<SaleModelApi> _filteredSales = [];
  List<SaleModelApi> recentSalesS = [];
  List<SaleModelApi> _sales = [];

  final Set<String> _loadedSaleIds = {};

  int _page = 1;
  final int _limit = 20;

  String? errorMessage;

  @override
  void initState() {
    super.initState();

    _scrollController.addListener(_onScroll);

    _initialLoad();
  }

  Future<void> _loadDashboardData() async {
    try {
      final summary = await _salesController.fetchSalesSummary(
        context: context,
        webUri: webUri,
      );

      if (!mounted) return;

      setState(() {
        _summary = {
          "totalRevenue": summary?["totalRevenue"] ?? 0,
          "collectedRevenue": summary?["totalPaid"] ?? 0,
          "outstandingRevenue": summary?["totalDue"] ?? 0,
        };
      });
    } catch (e) {
      debugPrint('Error loading dashboard: $e');

      if (!mounted) return;

      setState(() {
        errorMessage = e.toString();
      });

      if (e.toString().contains('SESSION_EXPIRED')) {
        return;
      }
    }
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;

    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _loadSales();
    }
  }

  Future<void> _initialLoad() async {
    setState(() {
      _isLoading = true;
    });

    _page = 1;
    _hasMore = true;

    _sales.clear();
    _filteredSales.clear();
    _loadedSaleIds.clear();

    await _loadDashboardData();
    await _loadSales();

    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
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
      final sales = await _salesController.fetchSales(
        context: context,
        webUri: webUri,
        page: _page,
        limit: _limit,
      );

      if (!mounted) return;

      final confirmedSales = sales.where((sale) {
        if (sale.status != "Confirmed") return false;

        final id = sale.id;

        if (id == null) return false;

        if (_loadedSaleIds.contains(id)) return false;

        _loadedSaleIds.add(id);

        return true;
      }).toList();

      setState(() {
        _sales.addAll(confirmedSales);

        /// Maintain filtered list
        _filteredSales = _sales;

        /// Pagination check
        if (sales.length < _limit) {
          _hasMore = false;
        }

        _page++;
      });
    } catch (e) {
      debugPrint("Error loading sales: $e");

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

  void _applySearchFilter(String query) {
    final lowerQuery = query.toLowerCase();

    if (lowerQuery.isEmpty) {
      setState(() {
        _filteredSales = _sales;
      });
      return;
    }

    setState(() {
      _filteredSales = _sales.where((sale) {
        return sale.invoiceNo!.toLowerCase().contains(lowerQuery) ||
            sale.customerName!.toLowerCase().contains(lowerQuery) ||
            sale.paymentStatus.toLowerCase().contains(lowerQuery);
      }).toList();
    });
  }

  Widget _buildSummarySection() {
    final summaryData = _summary ?? {};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        googleInterText(
          'Revenue Overview',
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
          itemCount: 3,
          itemBuilder: (context, index) {
            final items = [
              buildStatCard(
                'Total Revenue',
                '₹${(summaryData['totalRevenue'] ?? 0).toStringAsFixed(2)}',
                Icons.currency_rupee,
                Colors.green,
              ),

              buildStatCard(
                'Collected Amount',
                '₹${(summaryData['collectedRevenue'] ?? 0).toStringAsFixed(2)}',
                Icons.account_balance_wallet,
                Colors.blue,
              ),

              buildStatCard(
                'Outstanding Revenue',
                '₹${(summaryData['outstandingRevenue'] ?? 0).toStringAsFixed(2)}',
                Icons.pending_actions,
                Colors.orange,
              ),
            ];
            return items[index];
          },
        ),
      ],
    );
  }

  Widget _buildEmptySearchUI() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off, size: 50, color: Colors.grey.shade400),
          const SizedBox(height: 12),
          googleInterText(
            "No matching sales found",
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
          const SizedBox(height: 6),
          googleInterText(
            "Try a different invoice or customer name",
            fontSize: 13,
            color: Colors.grey,
          ),
        ],
      ),
    );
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
      return Center(child: _buildEmptySearchUI());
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

  Widget _buildMobile(bool isLargeScreen) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_summary != null) ...[
            _buildSummarySection(),
            const SizedBox(height: 20),
          ],

          const Divider(),

          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: googleInterText(
              'Revenue Sales',
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),

          textFormField(
            _searchController,
            (val) => null,
            hintText: "Search by Invoice or Customer...",
            onChanged: _applySearchFilter,
          ),

          const SizedBox(height: 10),

          Expanded(child: _buildSalesList()),
        ],
      ),
    );
  }

  Widget _buildWeb(bool isLargeScreen) {
    return Padding(
      padding: const EdgeInsets.all(18.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 4, child: _buildSummarySection()),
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
                /// Title
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: googleInterText(
                    'Revenue Sales',
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                /// Search
                textFormField(
                  _searchController,
                  (val) => null,
                  hintText: "Search by Invoice or Customer...",
                  onChanged: _applySearchFilter,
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

  Widget _buildBody() {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: AppBar(
        backgroundColor: ColorTheme.color.warehouseBackgroundColor,
        title: googleInterText(
          "Revenue Summary",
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
            onPressed: _initialLoad,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _isLoading
          ? buildDashboardSkeleton()
          : GestureDetector(
              onTap: () => FocusScope.of(context).unfocus(),
              child: SafeArea(
                child: LayoutBuilder(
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
              ),
            ),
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

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }
}
