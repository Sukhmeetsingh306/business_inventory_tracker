import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../api/model/login_model_api.dart';
import '../../api/controllers/customer_controllers_api.dart';
import '../../globals_variables.dart';
import '../../utils/code/screen/skeleton_screen.dart';
import '../../utils/code/text_code.dart';
import '../../utils/fonts/google_fonts_utils.dart';
import '../../utils/form/appTextButton_form.dart';
import '../../utils/theme/color/color_theme.dart';
import '../session/user_session.dart';
import 'create_customer_screen.dart';
import 'customer_account_screen.dart';

enum CustomerFilterType {
  all,
  due,
  credit,
  clear,
  dueGreaterThan,
  creditGreaterThan,
}

extension CustomerFilterTypeX on CustomerFilterType {
  String get label {
    switch (this) {
      case CustomerFilterType.all:
        return 'All Customers';
      case CustomerFilterType.due:
        return 'Due Customers';
      case CustomerFilterType.credit:
        return 'Credit Customers';
      case CustomerFilterType.clear:
        return 'Clear Filters';
      case CustomerFilterType.dueGreaterThan:
        return 'Due Greater Than';
      case CustomerFilterType.creditGreaterThan:
        return 'Credit Greater Than';
    }
  }

  String get subtitle {
    switch (this) {
      case CustomerFilterType.all:
        return 'Show every customer';
      case CustomerFilterType.due:
        return 'Customers with due balance';
      case CustomerFilterType.credit:
        return 'Customers with credit balance';
      case CustomerFilterType.clear:
        return 'Remove all active filters';
      case CustomerFilterType.dueGreaterThan:
        return 'Due balance above selected amount';
      case CustomerFilterType.creditGreaterThan:
        return 'Credit balance above selected amount';
    }
  }

  IconData get icon {
    switch (this) {
      case CustomerFilterType.all:
        return Icons.people_alt_rounded;
      case CustomerFilterType.due:
        return Icons.warning_amber_rounded;
      case CustomerFilterType.credit:
        return Icons.account_balance_wallet_rounded;
      case CustomerFilterType.clear:
        return Icons.filter_alt_off_rounded;
      case CustomerFilterType.dueGreaterThan:
        return Icons.trending_up_rounded;
      case CustomerFilterType.creditGreaterThan:
        return Icons.payments_rounded;
    }
  }

  bool get needsAmount {
    return this == CustomerFilterType.dueGreaterThan ||
        this == CustomerFilterType.creditGreaterThan;
  }
}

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
  CustomerFilterType _selectedFilter = CustomerFilterType.all;

  List<Map<String, dynamic>> customers = [];
  List<Map<String, dynamic>> filteredCustomers = [];

  bool isLoading = true;
  bool _showSearchBar = false;
  bool _isBodyRefreshing = false;

  String? _errorMessage;

  double _filterAmount = 0;

  final TextEditingController _amountController = TextEditingController();
  final TextEditingController searchController = TextEditingController();

  Timer? _debounce;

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

    if (customers.isEmpty) {
      isLoading = true;
    } else {
      _isBodyRefreshing = true;
    }

    _errorMessage = null;

    setState(() {});

    try {
      final data = await _customerApi.fetchCustomerList(
        context: context,
        webUri: webUri,
      );

      setState(() {
        customers = data;
        filteredCustomers = data;

        isLoading = false;
        _isBodyRefreshing = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        _isBodyRefreshing = false;
      });

      if (e.toString().contains('SESSION_EXPIRED')) {
        return;
      }
      setState(() {
        _errorMessage = "Failed to load customers. Please try again.";
        isLoading = false;
        _isBodyRefreshing = false;
      });
    }
  }

  void _applyFilters() {
    final searchLower = searchController.text.toLowerCase();

    filteredCustomers = customers.where((customer) {
      final name = (customer['name'] ?? '').toLowerCase();
      final phone = (customer['phone'] ?? '').toLowerCase();

      final totalDue = (customer['totalDue'] ?? 0).toDouble();

      final totalCredit = (customer['totalCredit'] ?? 0).toDouble();

      /// SEARCH
      final matchesSearch =
          searchLower.isEmpty ||
          name.contains(searchLower) ||
          phone.contains(searchLower);

      if (!matchesSearch) return false;

      /// FILTERS
      switch (_selectedFilter) {
        case CustomerFilterType.all:
          return true;

        case CustomerFilterType.due:
          return totalDue > 0;

        case CustomerFilterType.credit:
          return totalCredit > 0;

        case CustomerFilterType.clear:
          return totalDue == 0 && totalCredit == 0;

        case CustomerFilterType.dueGreaterThan:
          return totalDue > _filterAmount;

        case CustomerFilterType.creditGreaterThan:
          return totalCredit > _filterAmount;
      }
    }).toList();

    setState(() {});
  }

  void _onSearchChanged(String value) {
    if (_debounce?.isActive ?? false) {
      _debounce!.cancel();
    }

    _debounce = Timer(const Duration(milliseconds: 300), () {
      _applyFilters();
    });
  }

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
            onPressed: _showFilterBottomSheet,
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
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      softWrap: false,
                    ),
                  ),
                  const SizedBox(width: 8),

                  /// BALANCE
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const SizedBox(height: 12),
                      googleInterText(
                        "₹ ${netBalance.abs().toStringAsFixed(2)}",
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

  void _showFilterBottomSheet() {
    CustomerFilterType tempSelectedFilter = _selectedFilter;
    final TextEditingController tempAmountController = TextEditingController(
      text: _amountController.text,
    );
    double tempFilterAmount = _filterAmount;

    bool requiresAmount(CustomerFilterType type) {
      return type == CustomerFilterType.dueGreaterThan ||
          type == CustomerFilterType.creditGreaterThan;
    }

    String getFilterSubtitle(CustomerFilterType type) {
      switch (type) {
        case CustomerFilterType.all:
          return "Show every customer in the list";
        case CustomerFilterType.due:
          return "Show customers having due balance";
        case CustomerFilterType.credit:
          return "Show customers with credit balance";
        case CustomerFilterType.clear:
          return "Reset all applied filters";
        case CustomerFilterType.dueGreaterThan:
          return "Filter customers whose due is above an amount";
        case CustomerFilterType.creditGreaterThan:
          return "Filter customers whose credit is above an amount";
      }
    }

    IconData getFilterIcon(CustomerFilterType type) {
      switch (type) {
        case CustomerFilterType.all:
          return Icons.people_alt_rounded;
        case CustomerFilterType.due:
          return Icons.warning_amber_rounded;
        case CustomerFilterType.credit:
          return Icons.account_balance_wallet_rounded;
        case CustomerFilterType.clear:
          return Icons.filter_alt_off_rounded;
        case CustomerFilterType.dueGreaterThan:
          return Icons.trending_up_rounded;
        case CustomerFilterType.creditGreaterThan:
          return Icons.payments_rounded;
      }
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final needAmount = requiresAmount(tempSelectedFilter);

            return SafeArea(
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(context).viewInsets.bottom,
                ),
                child: Container(
                  decoration: const BoxDecoration(
                    color: Color(0xffF8F9FB),
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(28),
                    ),
                  ),
                  child: SingleChildScrollView(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Center(
                            child: Container(
                              width: 44,
                              height: 5,
                              decoration: BoxDecoration(
                                color: Colors.grey.shade400,
                                borderRadius: BorderRadius.circular(100),
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),

                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: const Color.fromRGBO(2, 70, 166, 0.10),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Icon(
                                  Icons.filter_alt_rounded,
                                  color: Color.fromRGBO(2, 70, 166, 1),
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    googleInterText(
                                      "Filter Customers",
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    const SizedBox(height: 2),
                                    googleInterText(
                                      "Choose a filter and refine the list",
                                      fontSize: 13,
                                      color: Colors.grey.shade600,
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                onPressed: () => Navigator.pop(context),
                                icon: const Icon(Icons.close_rounded),
                              ),
                            ],
                          ),

                          const SizedBox(height: 20),

                          googleInterText(
                            "Filter Type",
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                          const SizedBox(height: 14),
                          DropdownButtonFormField<CustomerFilterType>(
                            initialValue: tempSelectedFilter,
                            isExpanded: true,
                            borderRadius: BorderRadius.circular(16),
                            icon: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: const Color.fromRGBO(2, 70, 166, 0.08),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.keyboard_arrow_down_rounded,
                                color: Color.fromRGBO(2, 70, 166, 1),
                                size: 20,
                              ),
                            ),
                            decoration: InputDecoration(
                              //labelText: "Select filter",
                              hintText: "Choose customer filter",
                              filled: true,
                              fillColor: Colors.white,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 16,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide(
                                  color: Colors.grey.shade300,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide(
                                  color: Colors.grey.shade300,
                                ),
                              ),
                              focusedBorder: const OutlineInputBorder(
                                borderRadius: BorderRadius.all(
                                  Radius.circular(16),
                                ),
                                borderSide: BorderSide(
                                  color: Color.fromRGBO(2, 70, 166, 1),
                                  width: 1.4,
                                ),
                              ),
                            ),
                            selectedItemBuilder: (context) {
                              return CustomerFilterType.values.map((type) {
                                return Row(
                                  children: [
                                    Icon(
                                      type.icon,
                                      size: 18,
                                      color: const Color.fromRGBO(
                                        2,
                                        70,
                                        166,
                                        1,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        type.label,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              }).toList();
                            },
                            items: CustomerFilterType.values.map((type) {
                              final isSelected = tempSelectedFilter == type;

                              return DropdownMenuItem<CustomerFilterType>(
                                value: type,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 4,
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 34,
                                        height: 34,
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? const Color.fromRGBO(
                                                  2,
                                                  70,
                                                  166,
                                                  0.12,
                                                )
                                              : Colors.grey.shade100,
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                        child: Icon(
                                          type.icon,
                                          size: 18,
                                          color: isSelected
                                              ? const Color.fromRGBO(
                                                  2,
                                                  70,
                                                  166,
                                                  1,
                                                )
                                              : Colors.grey.shade700,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              type.label,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: isSelected
                                                    ? FontWeight.w600
                                                    : FontWeight.w500,
                                                color: Colors.black87,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              type.subtitle,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: Colors.grey.shade600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (isSelected)
                                        const Padding(
                                          padding: EdgeInsets.only(left: 8),
                                          child: Icon(
                                            Icons.check_circle_rounded,
                                            size: 18,
                                            color: Color.fromRGBO(
                                              2,
                                              70,
                                              166,
                                              1,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                            onChanged: (value) {
                              if (value == null) return;

                              setModalState(() {
                                tempSelectedFilter = value;

                                if (!value.needsAmount) {
                                  tempAmountController.clear();
                                  tempFilterAmount = 0;
                                }
                              });
                            },
                          ),

                          const SizedBox(height: 14),

                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.grey.shade200),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  getFilterIcon(tempSelectedFilter),
                                  size: 20,
                                  color: const Color.fromRGBO(2, 70, 166, 1),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: googleInterText(
                                    getFilterSubtitle(tempSelectedFilter),
                                    fontSize: 13,
                                    color: Colors.grey.shade700,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          if (needAmount) ...[
                            const SizedBox(height: 18),
                            googleInterText(
                              "Amount",
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: tempAmountController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: InputDecoration(
                                hintText: "Enter amount",
                                prefixIcon: const Icon(
                                  Icons.currency_rupee_rounded,
                                ),
                                filled: true,
                                fillColor: Colors.white,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 16,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: BorderSide(
                                    color: Colors.grey.shade300,
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: BorderSide(
                                    color: Colors.grey.shade300,
                                  ),
                                ),
                                focusedBorder: const OutlineInputBorder(
                                  borderRadius: BorderRadius.all(
                                    Radius.circular(16),
                                  ),
                                  borderSide: BorderSide(
                                    color: Color.fromRGBO(2, 70, 166, 1),
                                    width: 1.4,
                                  ),
                                ),
                              ),
                              onChanged: (value) {
                                tempFilterAmount = double.tryParse(value) ?? 0;
                              },
                            ),
                          ],

                          const SizedBox(height: 18),

                          googleInterText(
                            "Quick Picks",
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                          const SizedBox(height: 10),

                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _buildQuickFilterChip(
                                label: "All",
                                isSelected:
                                    tempSelectedFilter ==
                                    CustomerFilterType.all,
                                onTap: () {
                                  setModalState(() {
                                    tempSelectedFilter = CustomerFilterType.all;
                                    tempAmountController.clear();
                                    tempFilterAmount = 0;
                                  });
                                },
                              ),
                              _buildQuickFilterChip(
                                label: "Due",
                                isSelected:
                                    tempSelectedFilter ==
                                    CustomerFilterType.due,
                                onTap: () {
                                  setModalState(() {
                                    tempSelectedFilter = CustomerFilterType.due;
                                    tempAmountController.clear();
                                    tempFilterAmount = 0;
                                  });
                                },
                              ),
                              _buildQuickFilterChip(
                                label: "Credit",
                                isSelected:
                                    tempSelectedFilter ==
                                    CustomerFilterType.credit,
                                onTap: () {
                                  setModalState(() {
                                    tempSelectedFilter =
                                        CustomerFilterType.credit;
                                    tempAmountController.clear();
                                    tempFilterAmount = 0;
                                  });
                                },
                              ),
                              _buildQuickFilterChip(
                                label: "Clear",
                                isSelected:
                                    tempSelectedFilter ==
                                    CustomerFilterType.clear,
                                onTap: () {
                                  setModalState(() {
                                    tempSelectedFilter =
                                        CustomerFilterType.clear;
                                    tempAmountController.clear();
                                    tempFilterAmount = 0;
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
                                  onPressed: () => Navigator.pop(context),
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size.fromHeight(52),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    side: BorderSide(
                                      color: ColorTheme
                                          .color
                                          .warehouseBackgroundColor,
                                    ),
                                  ),
                                  child: googleInterText(
                                    "Cancel",
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,
                                    color: ColorTheme
                                        .color
                                        .warehouseBackgroundColor,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: () {
                                    setState(() {
                                      _selectedFilter = tempSelectedFilter;
                                      _amountController.text =
                                          tempAmountController.text;
                                      _filterAmount = tempFilterAmount;
                                    });

                                    Navigator.pop(context);
                                    _applyFilters();
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color.fromRGBO(
                                      2,
                                      70,
                                      166,
                                      1,
                                    ),
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    minimumSize: const Size.fromHeight(52),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  child: googleInterText(
                                    "Apply Filters",
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,
                                    color: ColorTheme.color.textWhiteColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildQuickFilterChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color.fromRGBO(2, 70, 166, 0.10)
              : Colors.white,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: isSelected
                ? const Color.fromRGBO(2, 70, 166, 0.35)
                : Colors.grey.shade300,
          ),
        ),
        child: googleInterText(
          label,
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: isSelected
              ? const Color.fromRGBO(2, 70, 166, 1)
              : Colors.grey.shade700,
        ),
      ),
    );
  }

  /// 🧠 MAIN BODY (Animated Search + List)
  Widget _buildBody(bool isLargeScreen) {
    if (isLoading) {
      return const SkeletonScreen(
        itemCount: 8,
        showHeader: false,
        showTopSummary: false,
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
                    _onSearchChanged('');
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
          secondChild: const SizedBox(
            width: double.infinity,
          ), // Maintains width during animation
        ),

        Expanded(
          child: Stack(
            children: [
              RefreshIndicator(
                onRefresh: _loadCustomers,
                child: ListView.builder(
                  cacheExtent: 1200,
                  padding: const EdgeInsets.all(12),
                  itemCount: filteredCustomers.length,
                  itemBuilder: (context, index) {
                    return _buildCustomerCard(filteredCustomers[index]);
                  },
                ),
              ),

              /// OVERLAY SKELETON
              if (_isBodyRefreshing)
                Positioned.fill(
                  child: Container(
                    color: Colors.white.withAlpha(216),
                    child: const SkeletonScreen(
                      itemCount: 8,
                      showHeader: false,
                      showTopSummary: false,
                    ),
                  ),
                ),
            ],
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
