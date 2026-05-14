// screens/sales/sales_dashboard_screen.dart
import 'dart:convert';

import 'package:business_inventory_app/globals_variables.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

import '../../api/controllers/sales_controller_api.dart';
import '../../api/model/login_model_api.dart';
import '../../api/model/sales_model_api.dart';
import '../../utils/code/reuseable_sale_code.dart';
import '../../utils/code/sales_fun_code.dart';
import '../../utils/code/screen/skeleton_screen.dart';
import '../../utils/fonts/google_fonts_utils.dart';
import '../../utils/theme/color/color_theme.dart';
import '../session/user_session.dart';
import 'report/sale_export_preview_screen.dart';

class SalesDashboardScreen extends StatefulWidget {
  final LoginModelApi user;

  const SalesDashboardScreen({super.key, required this.user});

  static String routeName(String companyName) => '/sales-Detail/$companyName';
  static String routePath(String companyName) => '/sales-Detail/:company';

  @override
  State<SalesDashboardScreen> createState() => _SalesDashboardScreenState();
}

class _SalesDashboardScreenState extends State<SalesDashboardScreen> {
  final SalesControllersApi _salesController = SalesControllersApi();
  LoginModelApi? _user;
  Map<String, dynamic>? _summary;
  List<SaleModelApi> _recentSales = [];
  bool _isLoading = true;

  int _lastNotifiedValue = -1;

  String? errorMessage;

  @override
  void initState() {
    super.initState();
    _loadUserAndData();
  }

  Future<void> _loadUserAndData() async {
    // Get user from session
    _user = UserSession.instance.value;
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      errorMessage = null;
    });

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
        _recentSales = recentSales;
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

  Widget _buildDashboardSkeleton() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isLargeScreen = constraints.maxWidth > 970;

        if (isLargeScreen) {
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
                        /// Summary Skeleton
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate:
                              const SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: 280,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                                childAspectRatio: 1.5,
                              ),
                          itemCount: 4,
                          itemBuilder: (_, __) {
                            return Container(
                              height: 120,
                              decoration: BoxDecoration(
                                color: Colors.grey.shade300,
                                borderRadius: BorderRadius.circular(12),
                              ),
                            );
                          },
                        ),

                        const SizedBox(height: 20),

                        /// Quick Actions Skeleton
                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                height: 70,
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade300,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Container(
                                height: 70,
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade300,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                Container(
                  width: 2,
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                ),

                Expanded(
                  flex: 6,
                  child: SizedBox(
                    height: MediaQuery.of(context).size.height,
                    child: const SkeletonScreen(
                      itemCount: 6,
                      showHeader: false,
                      showTopSummary: false,
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            /// Summary Skeleton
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
              itemBuilder: (_, __) {
                return Container(
                  height: 120,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(12),
                  ),
                );
              },
            ),

            const SizedBox(height: 20),

            /// Quick Actions Skeleton
            Row(
              children: [
                Expanded(
                  child: Container(
                    height: 70,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    height: 70,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            SizedBox(
              height: 600,
              child: const SkeletonScreen(
                itemCount: 6,
                showHeader: false,
                showTopSummary: false,
              ),
            ),
          ],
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
        _user = user;
        return _buildMainContent();
      },
    );
  }

  Widget _buildMainContent() {
    return ValueListenableBuilder<int>(
      valueListenable: SalesNotifier.notifier,
      builder: (_, value, ___) {
        // Only reload when the notifier value actually changes
        if (value != _lastNotifiedValue) {
          _lastNotifiedValue = value;

          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              _loadDashboardData();
            }
          });
        }

        return _buildBody();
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
            onPressed: () => _showExportOptions(),
            icon: Icon(Icons.downloading_outlined),
          ),
          IconButton(icon: Icon(Icons.refresh), onPressed: _loadDashboardData),
        ],
      ),
      body: _isLoading
          ? _buildDashboardSkeleton()
          : LayoutBuilder(
              builder: (context, constraints) {
                final bool isLargeScreen = constraints.maxWidth > 970;
                return RefreshIndicator(
                  onRefresh: _loadDashboardData,
                  child: isLargeScreen
                      ? _buildWeb(isLargeScreen)
                      : _buildContent(isLargeScreen),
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
                  _buildQuickActions(),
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
            child: SingleChildScrollView(
              child: RecentSalesWidget(
                user: _user!,
                recentSales: _recentSales,
                isLargeScreen: isLargeScreen,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(bool isLargeScreen) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_summary != null) ...[
          _buildSummarySection(),
          const SizedBox(height: 20),
        ],
        _buildQuickActions(),
        const SizedBox(height: 20),
        RecentSalesWidget(
          user: _user!,
          recentSales: _recentSales,
          isLargeScreen: isLargeScreen,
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
                      '/sales-Detail/${_user!.companyName}/total-sales-detail',
                      extra: _user!.toJson(),
                    );
                  } else {
                    context.push(
                      '/sales-Detail/${_user!.companyName}/total-sales-detail',
                      extra: _user!,
                    );
                  }
                },
                child: buildStatCard(
                  'Total Sales',
                  '${(summaryData['totalSales'] ?? 0) + (summaryData['cancelledSalesCount'])}',
                  Icons.receipt_long,
                  Colors.blue,
                ),
              ),
              InkWell(
                onTap: () {
                  if (kIsWeb) {
                    context.go(
                      '/sales-Detail/${_user!.companyName}/total-revenue-summary',
                      extra: _user!.toJson(),
                    );
                  } else {
                    context.push(
                      '/sales-Detail/${_user!.companyName}/total-revenue-summary',
                      extra: _user!,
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
                      '/sales-Detail/${_user!.companyName}/amount-due-summary',
                      extra: _user!.toJson(),
                    );
                  } else {
                    context.push(
                      '/sales-Detail/${_user!.companyName}/amount-due-summary',
                      extra: _user!,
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
                      '/sales-Detail/${_user!.companyName}/total-sold-detail',
                      extra: _user!.toJson(),
                    );
                  } else {
                    context.push(
                      '/sales-Detail/${_user!.companyName}/total-sold-detail',
                      extra: _user!,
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

  Widget _buildQuickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        googleInterText(
          'Quick Actions',
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
        SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: buildActionButton(
                'New Sale',
                Icons.add_circle_outline,
                Colors.green,
                () {
                  if (kIsWeb) {
                    context.go(
                      '/${_user!.companyName}/sales/add-sale',
                      extra: {'user': _user!},
                    );
                  } else {
                    context.push(
                      '/${_user!.companyName}/sales/add-sale',
                      extra: {'user': _user!},
                    );
                  }
                },
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: buildActionButton(
                'View All',
                Icons.list_alt,
                Colors.blue,
                () {
                  if (kIsWeb) {
                    context.go(
                      '/${_user!.companyName}/sales/list',
                      extra: {'user': _user!, 'summary': _summary},
                    );
                  } else {
                    context.push(
                      '/${_user!.companyName}/sales/list',
                      extra: {'user': _user!},
                    );
                  }
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  void _showMonthPicker() {
    final months = [
      "January",
      "February",
      "March",
      "April",
      "May",
      "June",
      "July",
      "August",
      "September",
      "October",
      "November",
      "December",
    ];

    showModalBottomSheet(
      context: context,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.all(16),
            child: googleInterText(
              'Select Month',
              color: ColorTheme.color.warehouseBackgroundColor,
              fontWeight: FontWeight.w700,
              fontSize: 18,
            ),
          ),
          Divider(height: 0),

          // List of months
          Expanded(
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: months.length,
              itemBuilder: (_, index) => ListTile(
                title: Text(months[index]),
                onTap: () {
                  Navigator.pop(context);
                  exportSales("month", month: index + 1);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showQuarterPicker() {
    final quarters = {
      "Q1 (Apr-Jun)": 1,
      "Q2 (Jul-Sep)": 2,
      "Q3 (Oct-Dec)": 3,
      "Q4 (Jan-Mar)": 4,
    };

    showModalBottomSheet(
      context: context,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: googleInterText(
              'Select Quarter',
              color: ColorTheme.color.warehouseBackgroundColor,
              fontWeight: FontWeight.w700,
              fontSize: 18,
            ),
          ),
          Divider(height: 0),
          Expanded(
            child: ListView(
              shrinkWrap: true,
              children: quarters.entries.map((q) {
                return ListTile(
                  title: Text(q.key),
                  onTap: () {
                    Navigator.pop(context);
                    exportSales("quarter", quarter: q.value);
                  },
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  void _showYearPicker() {
    final years = [
      "2024-25",
      "2025-26",
      "2026-27",
      "2027-28",
      "2028-29",
      "2029-30",
    ];

    showModalBottomSheet(
      context: context,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: googleInterText(
              'Select Financial Year',
              color: ColorTheme.color.warehouseBackgroundColor,
              fontWeight: FontWeight.w700,
              fontSize: 18,
            ),
          ),
          Divider(height: 0),
          Expanded(
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: years.length,
              itemBuilder: (_, index) => ListTile(
                title: Text(years[index]),
                onTap: () {
                  Navigator.pop(context);
                  exportSales("year", finYear: years[index]);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> exportSales(
    String range, {
    int? month,
    int? quarter,
    String? finYear,
  }) async {
    final pref = await SharedPreferences.getInstance();
    final token = pref.getString("auth_token");

    String url = "$webUri/sales/export?range=$range";
    if (month != null) url += "&month=$month";
    if (quarter != null) url += "&quarter=$quarter";
    if (finYear != null) url += "&finYear=$finYear";

    final response = await http.get(
      Uri.parse(url),
      headers: {
        "Authorization": "Bearer $token",
        "Accept": "application/json", //  This is required
      },
    );

    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body);

      if (decoded["success"] == true && decoded["data"] is List) {
        final List<SaleModelApi> saleModels = (decoded["data"] as List)
            .map((json) => SaleModelApi.fromJson(json))
            .toList();

        /// convert back to normalized JSON
        final List<Map<String, dynamic>> normalizedSales = saleModels
            .map((sale) => sale.toJson())
            .toList();

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => SalesExportPreviewScreen(
              salesData: normalizedSales,
              user: _user!,
            ),
          ),
        );
      } else {
        debugPrint("❌ Unexpected Response Data: ${response.body}");
      }
    } else {
      debugPrint("❌ Failed to export: ${response.body}");
    }
  }

  Widget _buildFilterOption(String title, Widget value, VoidCallback onTap) {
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
        child: value,
      ),
      onTap: () {
        Navigator.pop(context);
        onTap();
      },
    );
  }

  void _showExportOptions() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        titlePadding: EdgeInsets.zero,
        title: Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          decoration: BoxDecoration(
            color: ColorTheme.color.warehouseBackgroundColor,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(12),
              topRight: Radius.circular(12),
            ),
          ),
          child: googleInterText(
            "Select Export Type",
            color: ColorTheme.color.textWhiteColor,
          ),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        backgroundColor: ColorTheme.color.chipUnselectedColor,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildFilterOption(
              'By Month',
              Icon(
                Icons.calendar_month,
                color: const Color.fromARGB(225, 24, 64, 145),
              ),
              () => _showMonthPicker(),
            ),
            _buildFilterOption(
              "By Quarter",
              Icon(Icons.event, color: const Color.fromARGB(225, 24, 64, 145)),
              () => _showQuarterPicker(),
            ),
            _buildFilterOption(
              'By Financial Year',
              Icon(
                Icons.date_range,
                color: const Color.fromARGB(225, 24, 64, 145),
              ),
              () => _showYearPicker(),
            ),
            Divider(),
            // ListTile(
            //   leading: Icon(Icons.calendar_month),
            //   title: Text("By Month"),
            //   onTap: () {
            //     Navigator.pop(context);
            //     _showMonthPicker();
            //   },
            // ),
            // ListTile(
            //   leading: Icon(Icons.event),
            //   title: Text("By Quarter"),
            //   onTap: () {
            //     Navigator.pop(context);
            //     _showQuarterPicker();
            //   },
            // ),
            // ListTile(
            //   leading: Icon(Icons.date_range),
            //   title: Text("By Financial Year"),
            //   onTap: () {
            //     Navigator.pop(context);
            //     _showYearPicker();
            //   },
            // ),
          ],
        ),
      ),
    );
  }
}

Widget buildStatCard(String title, String value, IconData icon, Color color) {
  return Card(
    elevation: 3,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    child: Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: color, size: 28),
              Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              googleInterText(title, fontSize: 12, color: Colors.grey.shade600),
              SizedBox(height: 4),
              googleInterText(
                value,
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

Widget buildActionButton(
  String label,
  IconData icon,
  Color color,
  VoidCallback onTap,
) {
  return InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(12),
    child: Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color, width: 1.5),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 24),
          SizedBox(width: 8),
          googleInterText(
            label,
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ],
      ),
    ),
  );
}
