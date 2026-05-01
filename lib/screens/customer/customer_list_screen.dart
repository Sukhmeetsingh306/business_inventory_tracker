import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../api/model/login_model_api.dart';
import '../../api/controllers/customer_controllers_api.dart';
import '../../globals_variables.dart';
import '../../utils/code/text_code.dart';
import '../../utils/fonts/google_fonts_utils.dart';
import '../../utils/form/appTextButton_form.dart';
import '../../utils/theme/color/color_theme.dart';
import '../session/user_session.dart';
import 'create_customer_screen.dart';
import 'customer_account_screen.dart';

class CustomerListScreen extends StatefulWidget {
  final LoginModelApi user;
  const CustomerListScreen({super.key, required this.user});

  static String routeName(String companyName) => "/$companyName/customers";

  @override
  State<CustomerListScreen> createState() => _CustomerListScreenState();
}

class _CustomerListScreenState extends State<CustomerListScreen> {
  LoginModelApi? _user;

  final CustomerControllersApi _customerApi = CustomerControllersApi();

  List<Map<String, dynamic>> customers = [];
  List<Map<String, dynamic>> filteredCustomers = [];

  bool isLoading = true;
  bool _showSearchBar = false;
  String? _errorMessage;

  final TextEditingController searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    _user = UserSession.instance.value;
    _loadCustomers();
  }

  int get totalCustomers => customers.length;

  double getCustomerBalance(Map<String, dynamic> customer) {
    final credit = (customer['totalCredit'] ?? 0).toDouble();
    final due = (customer['totalDue'] ?? 0).toDouble();

    final balance = credit - due;

    if (balance.abs() < 0.01) return 0.0;

    return balance;
  }

  List<Map<String, dynamic>> get positiveBalanceCustomers =>
      customers.where((c) => getCustomerBalance(c) > 0).toList();

  List<Map<String, dynamic>> get negativeBalanceCustomers =>
      customers.where((c) => getCustomerBalance(c) < 0).toList();

  List<Map<String, dynamic>> get zeroBalanceCustomersList =>
      customers.where((c) => getCustomerBalance(c) == 0).toList();

  int get activePositiveCount => positiveBalanceCustomers.length;
  int get activeNegativeCount => negativeBalanceCustomers.length;
  int get zeroBalanceCustomers => zeroBalanceCustomersList.length;

  int get activeCustomers => customers.where((c) {
    final balance = getCustomerBalance(c);
    return balance > 0;
  }).length;

  // int get zeroBalanceCustomers => customers.where((c) {
  //   final balance = (c['balance'] ?? 0).toDouble();
  //   return balance == 0;
  // }).length;

  double get totalCredit => customers
      .where((c) => getCustomerBalance(c) > 0)
      .fold(0.0, (sum, c) => sum + getCustomerBalance(c));

  double get totalDue => customers
      .where((c) => getCustomerBalance(c) < 0)
      .fold(0.0, (sum, c) => sum + getCustomerBalance(c));

  double get totalBalance => totalCredit + totalDue;

  Future<void> _loadCustomers() async {
    if (_user == null) return;

    setState(() {
      isLoading = true;
      _errorMessage = null;
    });

    try {
      final data = await _customerApi.fetchCustomerList(
        context: context,
        webUri: webUri,
      );

      setState(() {
        customers = data;
        filteredCustomers = data;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      if (e.toString().contains('SESSION_EXPIRED')) {
        return;
      }
      setState(() {
        _errorMessage = "Failed to load customers. Please try again.";
        isLoading = false;
      });
    }
  }

  void _filterCustomers(String query) {
    final searchLower = query.toLowerCase();
    setState(() {
      if (query.isEmpty) {
        filteredCustomers = customers;
      } else {
        filteredCustomers = customers.where((customer) {
          final name = (customer['name'] ?? '').toLowerCase();
          final phone = (customer['phone'] ?? '').toLowerCase();
          return name.contains(searchLower) || phone.contains(searchLower);
        }).toList();
      }
    });
  }

  /// 🔝 TOP BAR (Search Toggle & Count)
  Widget _buildTopBar() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      color: Colors.white,
      child: Row(
        children: [
          Expanded(
            child: googleInterText(
              '${filteredCustomers.length} Customers Found',
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.filter_list, color: Colors.black87),
            onPressed: () {},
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
    );
  }

  /// 📊 LEFT SUMMARY PANEL (Web/Large Screen)
  Widget _buildLeftSummaryPanel() {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            googleInterText(
              'Customer Overview',
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: ColorTheme.color.warehouseBackgroundColor,
            ),
            const SizedBox(height: 20),
            GestureDetector(
              onTap: () {
                setState(() {
                  filteredCustomers = customers;
                });
              },
              child: summaryCard(
                title: 'Total Customers',
                value: totalCustomers.toString(),
                icon: Icons.people_outline,
                color: Colors.blue,
              ),
            ),
            GestureDetector(
              onTap: () {
                setState(() {
                  filteredCustomers = positiveBalanceCustomers;
                });
              },
              child: summaryCard(
                title: 'Active (With Balance)',
                value: activePositiveCount.toString(),
                icon: Icons.account_balance_wallet_outlined,
                color: Colors.green,
              ),
            ),
            GestureDetector(
              onTap: () {
                setState(() {
                  filteredCustomers = negativeBalanceCustomers;
                });
              },
              child: summaryCard(
                title: 'Active (With Negative Balance)',
                value: activeNegativeCount.toString(),
                icon: Icons.account_balance_wallet_outlined,
                color: Colors.redAccent,
              ),
            ),
            GestureDetector(
              onTap: () {
                setState(() {
                  filteredCustomers = zeroBalanceCustomersList;
                });
              },
              child: summaryCard(
                title: 'No Balance',
                value: zeroBalanceCustomers.toString(),
                icon: Icons.money_off_csred_outlined,
                color: Colors.orange,
              ),
            ),
            const SizedBox(height: 12),
            const Divider(),
            summaryCard(
              title: 'Total Credit',
              value: "₹${totalCredit.toStringAsFixed(2)}",
              icon: Icons.currency_rupee,
              color: Colors.purple,
            ),
            summaryCard(
              title: 'Total Due',
              value: "₹${totalDue.abs().toStringAsFixed(2)}",
              icon: Icons.currency_rupee,
              color: Colors.red,
            ),
            const SizedBox(height: 12),
            const Divider(),
            summaryCard(
              title: 'Total Balance',
              value: "₹${totalBalance.toStringAsFixed(2)}",
              icon: Icons.currency_rupee,
              color: Colors.orange,
            ),
            const SizedBox(height: 60),
          ],
        ),
      ),
    );
  }

  /// 🧱 CUSTOMER CARD
  Widget _buildCustomerCard(Map<String, dynamic> customer) {
    final name = customer["name"] ?? "";
    final phone = customer["phone"] ?? "";
    final balance = getCustomerBalance(customer);
    double parseAmount(dynamic value) {
      return double.tryParse(value?.toString() ?? "0") ?? 0;
    }

    final totalDue = parseAmount(customer["totalDue"]);
    final totalCredit = parseAmount(customer["totalCredit"]);
    final netBalance = parseAmount(customer["netBalance"]);

    final bool showDue = totalDue > 0;
    final bool showBalance = !(totalDue > totalCredit);

    Color balanceColor = netBalance < 0 ? Colors.red : Colors.green;

    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: () async {
          if (kIsWeb) {
            context.go(
              CustomerAccountScreen.routeName(
                widget.user.companyName,
                customer["_id"],
              ),
              extra: widget.user,
            );
          } else {
            final result = await context.push(
              CustomerAccountScreen.routeName(
                widget.user.companyName,
                customer["_id"],
              ),
              extra: widget.user,
            );

            if (result == true) {
              _loadCustomers(); // 🔥 refresh list
            }
          }
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              /// TOP ROW
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: ColorTheme.color.warehouseBackgroundColor
                          .withAlpha(30),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                      child: googleInterText(
                        name.isNotEmpty ? name[0].toUpperCase() : "C",
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: ColorTheme.color.warehouseBackgroundColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),

                  /// NAME + PHONE
                  Expanded(
                    child: googleInterText(
                      name,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  /// BALANCE
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      googleInterText(
                        "₹${netBalance.abs().toStringAsFixed(2)}",
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: balanceColor,
                      ),
                      Text(
                        balance > 0 ? "Due" : "Clear",
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(),
              const SizedBox(height: 12),

              /// BOTTOM INFO
              Row(
                children: [
                  Expanded(
                    child: buildInfoChip(
                      icon: Icons.phone,
                      label: 'Phone',
                      value: phone,
                      color: Colors.blue,
                    ),
                  ),
                  if (showBalance) const SizedBox(width: 8),
                  if (showBalance)
                    Expanded(
                      child: buildInfoChip(
                        icon: Icons.account_balance_wallet,
                        label: 'Balance',
                        value: "₹${balance.toStringAsFixed(2)}",
                        color: Colors.green,
                      ),
                    ),

                  if (showDue) const SizedBox(width: 8),

                  if (showDue)
                    Expanded(
                      child: buildInfoChip(
                        icon: Icons.account_balance_wallet,
                        label: 'Due',
                        value: "₹${totalDue.toStringAsFixed(2)}",
                        color: Colors.red,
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

  /// 🧠 MAIN BODY (Animated Search + List)
  Widget _buildBody(bool isLargeScreen) {
    if (isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            googleInterTextLato('Loading Customers...', fontSize: 18),
          ],
        ),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Colors.red.shade300),
            const SizedBox(height: 16),
            Text(
              'Error loading Customers',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.red.shade700,
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey),
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _loadCustomers,
              icon: const Icon(Icons.refresh),
              label: googleInterText('Retry', fontSize: 16),
            ),
          ],
        ),
      );
    }

    if (customers.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.inventory_2_outlined,
              size: isLargeScreen ? 80 : 64,
              color: ColorTheme.color.warehouseBackgroundColor,
            ),
            const SizedBox(height: 16),
            googleInterText(
              'No Customers yet',
              fontSize: isLargeScreen ? 24 : 20,
              fontWeight: FontWeight.w700,
              color: ColorTheme.color.warehouseBackgroundColor,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            googleInterText(
              'Add your first customer to get started',
              fontSize: isLargeScreen ? 16 : 14,
              fontWeight: FontWeight.w500,
              color: Colors.grey.shade600,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.all(10.0),
              child: buttonWithIcon(
                'Add Customer',
                Icon(Icons.add),
                onPressed: () async {
                  if (kIsWeb) {
                    context.go(
                      CreateCustomerScreen.routeName(widget.user.companyName),
                      extra: widget.user,
                    );
                  } else {
                    context.push(
                      CreateCustomerScreen.routeName(widget.user.companyName),
                      extra: widget.user,
                    );
                  }
                  _loadCustomers();
                },
                buttonWidth: isLargeScreen ? 300 : double.infinity,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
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
              controller: searchController,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: 'Search customers...',
                suffixIcon: IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    searchController.clear();
                    _filterCustomers('');
                    setState(() => _showSearchBar = false);
                  },
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onChanged: _filterCustomers,
            ),
          ),
          secondChild: const SizedBox(
            width: double.infinity,
          ), // Maintains width during animation
        ),

        /// 🔥 LIST
        Expanded(
          child: RefreshIndicator(
            onRefresh: _loadCustomers,
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: filteredCustomers.length,
              itemBuilder: (context, index) {
                return _buildCustomerCard(filteredCustomers[index]);
              },
            ),
          ),
        ),
      ],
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
    // Determine screen size for responsiveness
    final isLargeScreen = MediaQuery.of(context).size.width > 900;

    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: AppBar(
        backgroundColor: ColorTheme.color.warehouseBackgroundColor,
        title: googleInterText(
          "Customers",
          color: ColorTheme.color.textWhiteColor,
          fontWeight: FontWeight.w700,
          fontSize: 24,
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 6,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            tooltip: 'Refresh',
            onPressed: _loadCustomers,
          ),
          IconButton(
            icon: const Icon(Icons.add, color: Colors.white),
            tooltip: 'Add Customer',
            onPressed: () async {
              if (kIsWeb) {
                context.go(
                  CreateCustomerScreen.routeName(widget.user.companyName),
                  extra: widget.user,
                );
              } else {
                context.push(
                  CreateCustomerScreen.routeName(widget.user.companyName),
                  extra: widget.user,
                );
              }
              _loadCustomers();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          _buildTopBar(),
          Expanded(
            child: isLargeScreen
                ? Row(
                    children: [
                      Expanded(flex: 3, child: _buildLeftSummaryPanel()),
                      Expanded(
                        flex: 7,
                        child: _buildBody(isLargeScreen), // Call universal body
                      ),
                    ],
                  )
                : _buildBody(isLargeScreen), // Call universal body
          ),
        ],
      ),

      /// 🔥 RESPONSIVE FLOATING ACTION BUTTON POSITION
      floatingActionButtonLocation: isLargeScreen
          ? FloatingActionButtonLocation.startFloat
          : FloatingActionButtonLocation.endFloat,

      floatingActionButton: (customers.isEmpty)
          ? null
          : FloatingActionButton.extended(
              onPressed: () async {
                if (kIsWeb) {
                  context.go(
                    CreateCustomerScreen.routeName(widget.user.companyName),
                    extra: widget.user,
                  );
                } else {
                  context.push(
                    CreateCustomerScreen.routeName(widget.user.companyName),
                    extra: widget.user,
                  );
                }
                _loadCustomers();
              },
              backgroundColor: ColorTheme.color.warehouseBackgroundColor,
              icon: const Icon(Icons.add, color: Colors.white),
              label: googleInterText(
                'Add Customer',
                fontSize: 16,
                color: Colors.white,
              ),
            ),
    );
  }
}
