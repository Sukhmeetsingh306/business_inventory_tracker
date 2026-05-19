import 'package:business_inventory_app/screens/sales/add_new_sale.dart';
import 'package:business_inventory_app/utils/form/appTextButton_form.dart';
import 'package:business_inventory_app/utils/space_widget_utils.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';

import '../../api/controllers/customer_controllers_api.dart';
import '../../api/controllers/sales_controller_api.dart';
import '../../api/model/login_model_api.dart';
import '../../api/model/sale_return_model_api.dart';
import '../../api/model/sales_model_api.dart';
import '../../globals_variables.dart';
import '../../utils/code/reuseable_sale_code.dart';
import '../../utils/code/screen/skeleton_screen.dart';
import '../../utils/fonts/google_fonts_utils.dart';
import '../../utils/theme/color/color_theme.dart';
import '../session/user_session.dart';
import 'payment/view/customer_credit_full_screen.dart';
import 'payment/view/customer_payment_full_screen.dart';
import 'payment/view/customer_return_full_screen.dart';
import 'payment/view/customer_sales_full_screen.dart';
import 'payment/invoice/settlement_invoice_preview_screen.dart';
import 'payment/settlement_screen.dart';
import 'return_invoice/return_invoice_preview_screen.dart';

class CustomerAccountScreen extends StatefulWidget {
  final LoginModelApi user;
  final String customerId;

  const CustomerAccountScreen({
    super.key,
    required this.customerId,
    required this.user,
  });

  static String routeName(String companyName, String customerId) =>
      "/$companyName/customers/$customerId";

  @override
  State<CustomerAccountScreen> createState() => _CustomerAccountScreenState();
}

class _CustomerAccountScreenState extends State<CustomerAccountScreen>
    with SingleTickerProviderStateMixin {
  final CustomerControllersApi _customerControllerApi =
      CustomerControllersApi();
  final SalesControllersApi _salesControllersApi = SalesControllersApi();

  LoginModelApi? _user;

  Map<String, dynamic>? _customerAccount;

  bool _loading = true;
  bool _isExpanded = false;
  bool isTabInitialized = false;
  bool isRefreshing = false;
  bool _isBodyRefreshing = false;

  String? errorMessage;

  late TabController _tabController;

  int _previousTabIndex = 0;

  @override
  void initState() {
    super.initState();

    _tabController = TabController(length: 4, vsync: this);
    _previousTabIndex = _tabController.index;

    _tabController.addListener(() {
      final currentIndex = _tabController.index;
      if (currentIndex != _previousTabIndex) {
        _previousTabIndex = currentIndex;
        setState(() {});
      }
    });

    isTabInitialized = true;
    _loadCustomerData();
  }

  Future<void> _loadCustomerData() async {
    _user = UserSession.instance.value;
    await _loadCustomerAccount();
  }

  Future<void> _loadCustomerAccount() async {
    try {
      // INITIAL LOAD
      if (_customerAccount == null) {
        setState(() {
          _loading = true;
          errorMessage = null;
        });
      }
      // REFRESH ONLY
      else {
        setState(() {
          _isBodyRefreshing = true;
        });
      }

      final account = await _customerControllerApi.getCustomerAccount(
        context: context,
        customerId: widget.customerId,
        webUri: webUri,
      );

      if (!mounted) return;

      setState(() {
        _customerAccount = account;
        _loading = false;
        isRefreshing = false;
        _isBodyRefreshing = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        isRefreshing = false;
        _isBodyRefreshing = false;
        errorMessage = e.toString();
      });
    }
  }

  String _formatDate(dynamic dateValue) {
    if (dateValue == null) return "Date not available";

    try {
      // Handle different date formats
      DateTime date;

      if (dateValue is String) {
        date = DateTime.parse(dateValue);
      } else if (dateValue is int) {
        date = DateTime.fromMillisecondsSinceEpoch(dateValue);
      } else {
        return "Invalid date";
      }

      // Format as YYYY-MM-DD
      return "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";
    } catch (e) {
      return "Date not available";
    }
  }

  Widget _infoRow(String title, dynamic value) {
    if (value == null || value.toString().trim().isEmpty)
      return const SizedBox();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 70, // Fixed width so all values align nicely
            child: googleInterText(
              "$title:",
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade600,
            ),
          ),
          Expanded(
            child: googleInterText(
              value.toString(),
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  String? _buildAddress(Map<String, dynamic> customer) {
    // If formatted address exists → use it
    if (customer["address"] != null &&
        customer["address"].toString().trim().isNotEmpty) {
      return customer["address"];
    }

    final comp = customer["addressComponents"];

    if (comp == null) return null;

    final parts = [
      comp["street"],
      comp["city"],
      comp["state"],
      comp["postalCode"],
      comp["country"],
    ];

    // Remove null/empty values
    final filtered = parts
        .where((e) => e != null && e.toString().trim().isNotEmpty)
        .toList();

    if (filtered.isEmpty) return null;

    return filtered.join(", ");
  }

  Widget _buildCustomerHeader(
    Map<String, dynamic> customer,
    num totalDue,
    num totalCredit,
  ) {
    final netBalance = totalCredit - totalDue;
    final isDue = netBalance < 0;

    return GestureDetector(
      onTap: () {
        setState(() {
          _isExpanded = !_isExpanded;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOut,
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            /// 🔹 TOP USER INFO
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: Colors.blue.withAlpha(30),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Text(
                      customer["name"]?[0] ?? "C",
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        customer["name"] ?? "",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        softWrap: false,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),

                      const SizedBox(height: 4),

                      Text(
                        customer["phone"] ?? "",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 12),

                /// NET BALANCE
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      "₹ ${netBalance.abs().toStringAsFixed(2)}",
                      style: TextStyle(
                        color: isDue ? Colors.red : Colors.green,
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                      ),
                    ),
                    Text(
                      isDue ? "Due" : "Advance",
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),

                // /// 🔽 Expand Icon
                // Icon(
                //   _isExpanded
                //       ? Icons.keyboard_arrow_up
                //       : Icons.keyboard_arrow_down,
                // ),
              ],
            ),

            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 12),

            /// 🔹 SUMMARY ROW
            Row(
              children: [
                Expanded(
                  child: _summaryCard("Total Due", totalDue, Colors.red),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _summaryCard("Credit", totalCredit, Colors.green),
                ),
              ],
            ),

            /// 🔥 EXPANDED SECTION
            AnimatedCrossFade(
              duration: const Duration(milliseconds: 300),
              crossFadeState: _isExpanded
                  ? CrossFadeState.showSecond
                  : CrossFadeState.showFirst,
              firstChild: const SizedBox(),
              secondChild: Column(
                children: [
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 12),

                  _infoRow("Email", customer["email"]),
                  _infoRow("PAN", customer["panNumber"]),
                  _infoRow("GST", customer["gstNumber"]),
                  _infoRow("Address", _buildAddress(customer)),
                  _infoRow("Notes", customer["notes"]),

                  const SizedBox(height: 12),

                  Align(
                    alignment: Alignment.centerRight,
                    child: Container(
                      width: 160,
                      height: 52,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        gradient: LinearGradient(
                          colors: [
                            ColorTheme.color.warehouseBackgroundColor,
                            ColorTheme.color.warehouseBackgroundColor,
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: TextButton.icon(
                        onPressed: () async {
                          if (kIsWeb) {
                            context.go(
                              "/${widget.user.companyName}/customers/edit/${widget.customerId}",
                              extra: {
                                "user": widget.user,
                                "customer": customer,
                              },
                            );
                          } else {
                            final result = await context.push(
                              "/${widget.user.companyName}/customers/edit/${widget.customerId}",
                              extra: {
                                "user": widget.user,
                                "customer": customer,
                              },
                            );

                            if (result == true) {
                              _loadCustomerAccount();
                            }
                          }
                        },
                        label: Text(
                          "Edit Details",
                          style: GoogleFonts.getFont(
                            'Inter',
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                        icon: Icon(
                          Icons.edit_outlined,
                          size: 20,
                          color: ColorTheme.color.whiteColor,
                        ),
                        style: ButtonStyle(
                          shape:
                              WidgetStateProperty.all<RoundedRectangleBorder>(
                                RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                          padding: WidgetStateProperty.all<EdgeInsets>(
                            const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 14,
                            ),
                          ),
                          textStyle: WidgetStateProperty.all<TextStyle>(
                            GoogleFonts.getFont(
                              'Inter',
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Align(
                  //   alignment: Alignment.centerRight,
                  //   child: OutlinedButton.icon(
                  //     onPressed: () => _openEditCustomer(customer),
                  //     icon: Icon(
                  //       Icons.edit_outlined,
                  //       size: 18,
                  //       color: ColorTheme.color.warehouseBackgroundColor,
                  //     ),
                  //     label: googleInterText(
                  //       "Edit Details",
                  //       fontSize: 13,
                  //       fontWeight: FontWeight.w600,
                  //       color: ColorTheme.color.warehouseBackgroundColor,
                  //     ),
                  //     style: OutlinedButton.styleFrom(
                  //       side: BorderSide(
                  //         color: ColorTheme.color.warehouseBackgroundColor,
                  //       ),
                  //       padding: const EdgeInsets.symmetric(
                  //         horizontal: 20,
                  //         vertical: 10,
                  //       ),
                  //       shape: RoundedRectangleBorder(
                  //         borderRadius: BorderRadius.circular(8),
                  //       ),
                  //     ),
                  //   ),
                  // ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _summaryCard(String title, num value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: color.withAlpha(30),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Text(title, style: TextStyle(fontSize: 12, color: color)),
          const SizedBox(height: 4),
          Text(
            "₹${value.toStringAsFixed(2)}",
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _salesTab(bool isLargeScreen) {
    final sales = _customerAccount!["sales"] ?? [];

    if (sales.isEmpty) {
      return _buildEmptySalesState(isLargeScreen);
    }

    final List<SaleModelApi> recentSales = sales
        .take(10)
        .map<SaleModelApi>((sale) => SaleModelApi.fromJson(sale))
        .toList();

    return ListView(
      // physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 12),
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      children: [
        Container(
          width: double.infinity,
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: GestureDetector(
            onTap: _customerAccount == null
                ? null
                : () {
                    context.push(
                      CustomerSalesFullScreen.routeName(
                        _user!.companyName,
                        widget.customerId,
                      ),
                      extra: {
                        "user": _user,
                        "customerName":
                            _customerAccount?["customer"]?["name"] ??
                            "Customer",
                      },
                    );
                  },
            child: buildStatCardDetail(
              'Total Invoices',
              '${recentSales.length}',
              Icons.receipt_long,
              ColorTheme.color.warehouseBackgroundColor,
              isLarge: true,
              showBadge: false,
            ),
          ),
        ),

        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              googleInterText(
                'Sales',
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
              TextButton(
                onPressed: _customerAccount == null
                    ? null
                    : () {
                        context.push(
                          CustomerSalesFullScreen.routeName(
                            _user!.companyName,
                            widget.customerId,
                          ),
                          extra: {
                            "user": _user,
                            "customerName":
                                _customerAccount?["name"] ?? "Customer",
                          },
                        );
                      },
                child: googleInterText(
                  "View All →",
                  fontSize: 14,
                  color: ColorTheme.color.warehouseBackgroundColor,
                ),
              ),
            ],
          ),
        ),

        /// 🔹 SALES LIST
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: RecentSalesWidget(
            user: widget.user,
            recentSales: recentSales,
            isLargeScreen: isLargeScreen,
            viewAll: false,
          ),
        ),
      ],
    );
  }

  @override
  void didUpdateWidget(covariant CustomerAccountScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.customerId != widget.customerId) {
      _loadCustomerAccount();
    }
  }

  Widget _buildEmptySalesState(bool isLargeScreen) {
    return ListView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: EdgeInsets.all(isLargeScreen ? 40 : 24),
      children: [
        SizedBox(height: isLargeScreen ? 140 : 75),

        Icon(
          Icons.receipt_long_outlined,
          size: isLargeScreen ? 80 : 64,
          color: ColorTheme.color.warehouseBackgroundColor,
        ),

        SizedBox(height: 24),

        googleInterText(
          'No Sales Found',
          fontSize: isLargeScreen ? 24 : 20,
          fontWeight: FontWeight.w700,
          color: ColorTheme.color.warehouseBackgroundColor,
          textAlign: TextAlign.center,
        ),

        SizedBox(height: 12),

        googleInterText(
          'This customer has no sales invoices in their account yet.',
          fontSize: 16,
          fontWeight: FontWeight.w500,
          color: Colors.grey.shade600,
          textAlign: TextAlign.center,
        ),

        SizedBox(height: 32),

        buttonWithIcon(
          'Create First Sale',
          Icon(Icons.add),
          onPressed: () {
            final customer = _customerAccount!["customer"];
            final route = AddNewSale.routeName(_user!.companyName);
            final extraData = {"user": widget.user, "customer": customer};

            if (kIsWeb) {
              context.go(route, extra: extraData);
            } else {
              context.push(route, extra: extraData);
            }
          },
        ),
      ],
    );
  }

  Widget _returnsTab(bool isLargeScreen) {
    final returns = _customerAccount!["returns"] ?? [];

    if (returns.isEmpty) {
      return _buildEmptyReturnsState(isLargeScreen);
    }

    final recentReturns = returns.take(10).toList();
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 12),
      physics: const BouncingScrollPhysics(),
      itemCount: recentReturns.length + 1,
      itemBuilder: (context, index) {
        /// 🔹 HEADER (scrolls with list ✅)
        if (index == 0) {
          return Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: () {
                    context.push(
                      CustomerReturnsFullScreen.routeName(
                        _user!.companyName,
                        widget.customerId,
                      ),
                      extra: {
                        "user": _user,
                        "customerName": _customerAccount?["customer"]?["name"],
                        "returns": _customerAccount?["returns"], // ✅ ADD THIS
                      },
                    );
                  },
                  child: buildStatCardDetail(
                    'Total Returns',
                    '${returns.length}',
                    Icons.keyboard_return,
                    ColorTheme.color.returnColor,
                    isLarge: true,
                    showBadge: false,
                  ),
                ),
                sizedBoxH5(),
                Padding(
                  padding: EdgeInsetsGeometry.only(top: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      googleInterText(
                        'Returns',
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                      TextButton(
                        onPressed: _customerAccount == null
                            ? null
                            : () {
                                context.push(
                                  CustomerReturnsFullScreen.routeName(
                                    _user!.companyName,
                                    widget.customerId,
                                  ),
                                  extra: {
                                    "user": _user,
                                    "customerName":
                                        _customerAccount?["customer"]?["name"],
                                    "returns":
                                        _customerAccount?["returns"], // ✅ ADD THIS
                                  },
                                );
                              },
                        child: googleInterText(
                          "View All →",
                          fontSize: 14,
                          color: ColorTheme.color.returnColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        /// 🔹 RETURN ITEMS
        final item = recentReturns[index - 1];

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _buildReturnTile(item, isLargeScreen),
        );
      },
    );
  }

  Widget _buildReturnTile(Map<String, dynamic> item, bool isLargeScreen) {
    final amount = (item["totalReturnAmount"] ?? 0).toDouble();

    return GestureDetector(
      onTap: () async {
        final saleReturn = SaleReturnModelApi.fromJson(item);

        /// 🔥 Fetch original sale
        final originalSale = await _salesControllersApi.fetchSaleById(
          context: context,
          saleId: saleReturn.originalSale,
          webUri: webUri,
        );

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

        // final saleReturn = SaleReturnModelApi.fromJson(item);

        // /// 🔥 Fetch original sale
        // final originalSale = await _salesControllersApi.fetchSaleById(
        //   context: context,
        //   saleId: saleReturn.originalSale,
        //   webUri: webUri,
        // );

        // Navigator.push(
        //   context,
        //   MaterialPageRoute(
        //     builder: (_) => ReturnInvoicePreviewScreen(
        //       returnData: saleReturn,
        //       user: widget.user,
        //     ),
        //   ),
        // );
      },
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              /// 🔹 ICON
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

              /// 🔹 DETAILS
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    googleInterText(
                      'Return #${item["returnInvoiceNo"] ?? "N/A"}',
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),

                    const SizedBox(height: 4),

                    Row(
                      children: [
                        googleInterText(
                          "Invoice #${item["originalInvoiceNo"] ?? ""}",
                          fontSize: 13,
                          color: Colors.grey.shade600,
                        ),
                        const SizedBox(width: 6),
                        googleInterText(
                          _formatDate(item["createdAt"]),
                          fontSize: 13,
                          color: Colors.grey.shade600,
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              /// 🔹 AMOUNT
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  googleInterText(
                    '₹${amount.toStringAsFixed(2)}',
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.orange.shade700,
                  ),

                  const SizedBox(height: 4),

                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.orange.shade600),
                    ),
                    child: googleInterText(
                      "Returned",
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Colors.orange.shade700,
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

  /// 🔹 EMPTY STATE (Matching Sales)
  Widget _buildEmptyReturnsState(bool isLargeScreen) {
    return ListView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: EdgeInsets.all(isLargeScreen ? 40 : 24),
      children: [
        SizedBox(height: isLargeScreen ? 150 : 75),
        Icon(
          Icons.keyboard_return_outlined,
          size: isLargeScreen ? 80 : 64,
          color: ColorTheme.color.warehouseBackgroundColor,
        ),
        const SizedBox(height: 24),
        googleInterText(
          'No Returns Found',
          fontSize: isLargeScreen ? 24 : 20,
          fontWeight: FontWeight.w700,
          color: ColorTheme.color.warehouseBackgroundColor,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: isLargeScreen ? 40 : 24),
          child: googleInterText(
            'This customer has no return invoices in their account.',
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: Colors.grey.shade600,
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }

  Widget _creditTab(bool isLargeScreen) {
    final credits = _customerAccount!["credits"] ?? [];

    if (credits.isEmpty) {
      return _buildEmptyCreditsState(isLargeScreen);
    }

    final recentCredits = credits.take(10).toList();

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 12),
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      itemCount: recentCredits.length + 1, // +1 for header
      itemBuilder: (context, index) {
        if (index == 0) {
          return Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkWell(
                  onTap: () {
                    context.push(
                      CustomerCreditsFullScreen.routeName(
                        _user!.companyName,
                        widget.customerId,
                      ),
                      extra: {
                        "user": _user,
                        "customerName": _customerAccount?["customer"]?["name"],
                      },
                    );
                  },
                  child: buildStatCardDetail(
                    'Store Credit Logs',
                    '${credits.length}',
                    Icons.account_balance_wallet,
                    ColorTheme.color.creditColor,
                    isLarge: true,
                    showBadge: false,
                  ),
                ),
                sizedBoxH5(),
                Padding(
                  padding: EdgeInsetsGeometry.only(top: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      googleInterText(
                        'Credit History',
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                      TextButton(
                        onPressed: _customerAccount == null
                            ? null
                            : () {
                                context.push(
                                  CustomerCreditsFullScreen.routeName(
                                    _user!.companyName,
                                    widget.customerId,
                                  ),
                                  extra: {
                                    "user": _user,
                                    "customerName": _customerAccount?["name"],
                                  },
                                );
                              },
                        child: googleInterText(
                          "View All →",
                          fontSize: 14,
                          color: ColorTheme.color.creditColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        final credit = recentCredits[index - 1];
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _buildCreditTile(credit, isLargeScreen),
        );
      },
    );
  }

  Widget _buildCreditTile(Map<String, dynamic> credit, bool isLargeScreen) {
    final creditAmount = (credit["creditAmount"] ?? 0).toDouble();
    final remainingAmount = (credit["remainingAmount"] ?? 0).toDouble();
    final usedAmount = creditAmount - remainingAmount;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            /// 🔹 ICON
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

            /// 🔹 DETAILS
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  googleInterText(
                    'Credit Added (Return)',
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                  const SizedBox(height: 4),
                  googleInterText(
                    credit["createdAt"] != null
                        ? _formatDate(credit["createdAt"])
                        : "System Adjustment",
                    fontSize: 13,
                    color: Colors.grey.shade600,
                  ),

                  /// 🔥 USED INFO
                  if (usedAmount > 0)
                    googleInterText(
                      'Used: ₹${usedAmount.toStringAsFixed(2)}',
                      fontSize: 12,
                      color: Colors.orange,
                    ),
                ],
              ),
            ),

            /// 🔹 AMOUNT
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                googleInterText(
                  '₹${creditAmount.toStringAsFixed(2)}',
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.purple.shade700,
                ),
                const SizedBox(height: 4),

                // /// 🔥 REMAINING BADGE
                // Container(
                //   padding: const EdgeInsets.symmetric(
                //     horizontal: 8,
                //     vertical: 4,
                //   ),
                //   decoration: BoxDecoration(
                //     color: remainingAmount > 0
                //         ? Colors.green.withOpacity(0.1)
                //         : Colors.grey.withOpacity(0.1),
                //     borderRadius: BorderRadius.circular(12),
                //     border: Border.all(
                //       color: remainingAmount > 0
                //           ? Colors.green.shade600
                //           : Colors.grey.shade500,
                //     ),
                //   ),
                //   child: googleInterText(
                //     "Remaining: ₹${remainingAmount.toStringAsFixed(2)}",
                //     fontSize: 11,
                //     fontWeight: FontWeight.w600,
                //     color: remainingAmount > 0
                //         ? Colors.green.shade700
                //         : Colors.grey.shade700,
                //   ),
                // ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyCreditsState(bool isLargeScreen) {
    return ListView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: EdgeInsets.all(isLargeScreen ? 40 : 24),
      children: [
        SizedBox(height: isLargeScreen ? 150 : 75),
        Icon(
          Icons.account_balance_wallet_outlined,
          size: isLargeScreen ? 80 : 64,
          color: ColorTheme.color.warehouseBackgroundColor,
        ),
        const SizedBox(height: 24),
        googleInterText(
          'No Store Credit',
          fontSize: isLargeScreen ? 24 : 20,
          fontWeight: FontWeight.w700,
          color: ColorTheme.color.warehouseBackgroundColor,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: isLargeScreen ? 40 : 24),
          child: googleInterText(
            'This customer does not have any active store credit or credit history.',
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: Colors.grey.shade600,
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }

  // ==========================================
  // 🔹 PAYMENTS TAB & WIDGETS
  // ==========================================

  Widget _paymentsTab(bool isLargeScreen) {
    final payments = _customerAccount!["payments"] ?? [];

    if (payments.isEmpty) {
      return _buildEmptyPaymentsState(isLargeScreen);
    }

    final recentPayments = payments.take(10).toList();

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 12),
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      itemCount: recentPayments.length + 1, // +1 for header
      itemBuilder: (context, index) {
        if (index == 0) {
          return Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkWell(
                  onTap: () {
                    context.push(
                      CustomerPaymentsFullScreen.routeName(
                        _user!.companyName,
                        widget.customerId,
                      ),
                      extra: {
                        "user": _user,
                        "customerName": _customerAccount?["name"],
                      },
                    );
                  },
                  child: buildStatCardDetail(
                    'Total Payments Received',
                    '${payments.length}',
                    Icons.payments,
                    ColorTheme.color.paymentColor,
                    isLarge: true,
                    showBadge: false,
                  ),
                ),
                sizedBoxH5(),
                Padding(
                  padding: EdgeInsetsGeometry.only(top: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      googleInterText(
                        'Payment History',
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                      TextButton(
                        onPressed: () {
                          context.push(
                            CustomerPaymentsFullScreen.routeName(
                              _user!.companyName,
                              widget.customerId,
                            ),
                            extra: {
                              "user": _user,
                              "customerName": _customerAccount?["name"],
                            },
                          );
                        },
                        child: googleInterText(
                          "View All →",
                          fontSize: 14,
                          color: ColorTheme.color.paymentColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        final payment = recentPayments[index - 1];
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _buildPaymentTile(payment, isLargeScreen),
        );
      },
    );
  }

  void _openSettlementReceipt(Map<String, dynamic> payment) {
    final transactionType = payment["transactionType"];
    final isRefund = transactionType == "refund";
    final isStoreCredit = transactionType == "store_credit";

    final settlementData = {
      "customer": _customerAccount!["customer"],
      "amount": (payment["totalAmount"] ?? 0).toDouble(),
      "paymentMethod": payment["paymentMethod"] ?? "N/A",
      "type": isRefund
          ? "Pay Customer"
          : isStoreCredit
          ? "Store Credit Used"
          : "Receive Payment",
      "date": payment["createdAt"] ?? DateTime.now().toString(),
      "remainingDue": payment["remainingDueAfter"] ?? 0,
      "remainingCredit": payment["remainingCreditAfter"] ?? 0,
      "transactionType": transactionType,
      "referenceType": payment["referenceType"],
      "notes": payment["notes"] ?? "",
    };

    context.push(
      SettlementInvoicePreviewScreen.routeName(
        widget.user.companyName,
        _customerAccount!["customer"]["_id"],
      ),
      extra: {
        "settlement": settlementData,
        "user": {"companyName": widget.user.companyName},
      },
    );
  }

  Widget _buildPaymentTile(Map<String, dynamic> payment, bool isLargeScreen) {
    final amount = (payment["totalAmount"] ?? 0).toDouble();
    final method =
        payment["paymentMethod"]?.toString().toUpperCase() ?? "UNKNOWN";

    final transactionType = payment["transactionType"];
    final referenceType = payment["referenceType"];

    final isRefund = transactionType == "refund";

    final isCreditUsed =
        transactionType == "store_credit" && referenceType == "credit_used";

    final isCreditAdded =
        transactionType == "store_credit" && referenceType == "credit_added";
    final isDueAdded = transactionType == "due" && referenceType == "due_added";

    final tileColor = isCreditUsed || isCreditAdded
        ? Colors.deepPurple
        : isRefund
        ? Colors.red
        : isDueAdded
        ? Colors.orange
        : Colors.teal;

    final tileIcon = isCreditUsed || isCreditAdded
        ? Icons.account_balance_wallet_outlined
        : isRefund
        ? Icons.undo
        : isDueAdded
        ? Icons.add_card
        : Icons.payments_outlined;

    final title = isCreditUsed
        ? "Store Credit Used"
        : isCreditAdded
        ? "Store Credit Added"
        : isRefund
        ? "Refund Refunded"
        : isDueAdded
        ? "Due Added"
        : "Payment Received";

    final badge = isCreditUsed
        ? "CREDIT USED"
        : isCreditAdded
        ? "CREDIT ADDED"
        : isRefund
        ? "REFUND"
        : isDueAdded
        ? "DUE ADDED"
        : "PAYMENT";

    final statusText = isCreditUsed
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
              /// 🔹 ICON
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: tileColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(tileIcon, color: tileColor.shade600),
              ),
              const SizedBox(width: 16),

              /// 🔹 DETAILS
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

                        /// 🔥 TYPE BADGE
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: tileColor.withOpacity(0.1),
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

              /// 🔹 AMOUNT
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
                      color: tileColor.withOpacity(0.1),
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

  Widget _buildEmptyPaymentsState(bool isLargeScreen) {
    return ListView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: EdgeInsets.all(isLargeScreen ? 40 : 24),
      children: [
        SizedBox(height: isLargeScreen ? 150 : 75),
        Icon(
          Icons.payments_outlined,
          size: isLargeScreen ? 80 : 64,
          color: ColorTheme.color.warehouseBackgroundColor,
        ),
        const SizedBox(height: 24),
        googleInterText(
          'No Payments Found',
          fontSize: isLargeScreen ? 24 : 20,
          fontWeight: FontWeight.w700,
          color: ColorTheme.color.warehouseBackgroundColor,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: isLargeScreen ? 40 : 24),
          child: googleInterText(
            'This customer has not made any direct payments yet.',
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: Colors.grey.shade600,
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }

  Widget _buildWeb(
    dynamic customer,
    num totalDue,
    num totalCredit,
    bool isLargeScreen,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 4,
          child: SingleChildScrollView(
            child: _buildCustomerHeader(customer, totalDue, totalCredit),
          ),
        ),
        Container(
          width: 2,
          margin: const EdgeInsets.symmetric(horizontal: 16),
          color: Colors.transparent,
        ),
        Expanded(
          flex: 6,
          child: SizedBox.expand(
            child: TabBarView(
              controller: _tabController,
              physics: NeverScrollableScrollPhysics(),
              children: [
                _salesTab(isLargeScreen),
                _returnsTab(isLargeScreen),
                _creditTab(isLargeScreen),
                _paymentsTab(isLargeScreen),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMobile(
    dynamic customer,
    num totalDue,
    num totalCredit,
    bool isLargeScreen,
  ) {
    return RefreshIndicator(
      onRefresh: _loadCustomerAccount,
      color: ColorTheme.color.warehouseBackgroundColor,
      child: Column(
        children: [
          _buildCustomerHeader(customer, totalDue, totalCredit),
          Divider(height: 1),
          Expanded(
            child: SizedBox.expand(
              child: TabBarView(
                controller: _tabController,
                physics: kIsWeb
                    ? NeverScrollableScrollPhysics()
                    : BouncingScrollPhysics(
                        parent: AlwaysScrollableScrollPhysics(),
                      ),
                children: [
                  _salesTab(isLargeScreen),
                  _returnsTab(isLargeScreen),
                  _creditTab(isLargeScreen),
                  _paymentsTab(isLargeScreen),
                ],
              ),
            ),
          ),
        ],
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
        _user = user;
        return _buildMainContent();
      },
    );
  }

  Widget _buildMainContent() {
    final isLargeScreen = MediaQuery.of(context).size.width > 900;

    if (_loading) {
      return Scaffold(
        appBar: AppBar(
          backgroundColor: const Color.fromRGBO(2, 70, 166, 1),
          elevation: 6,
          centerTitle: true,
          iconTheme: const IconThemeData(color: Colors.white),
          title: googleInterText(
            "Customer",
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 24,
          ),
          bottom: TabBar(
            controller: _tabController,
            indicatorColor: Colors.white,
            indicatorWeight: 3.0,
            labelColor: Colors.white,
            unselectedLabelColor: const Color.fromARGB(255, 208, 208, 211),
            tabs: const [
              Tab(text: "Sales"),
              Tab(text: "Returns"),
              Tab(text: "Credit"),
              Tab(text: "Payments"),
            ],
          ),
        ),

        body: const SkeletonScreen(
          itemCount: 5,
          showHeader: true,
          showTopSummary: true,
        ),
      );
    }

    if (_customerAccount == null) {
      return const Scaffold(body: Center(child: Text("Customer not found")));
    }

    final customer = _customerAccount!["customer"] ?? {};
    final totalDue = _customerAccount!["totalDue"] ?? 0;
    final totalCredit = _customerAccount!["totalCredit"] ?? 0;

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
          customer["name"] ?? "Customer",
          color: Colors.white, // Pure white for high contrast
          fontWeight: FontWeight.w700,
          fontSize: 24,
        ),
        actions: [
          IconButton(
            tooltip: "Refresh",
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            onPressed: () async {
              await _loadCustomerAccount();
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white, // Keeps the selection line sharp
          indicatorWeight: 3.0,
          labelColor: Colors.white, // Selected Tab Text
          unselectedLabelColor: const Color.fromARGB(
            255,
            208,
            208,
            211,
          ), // Professional Neutral Grey
          labelStyle: GoogleFonts.inter(
            fontWeight: FontWeight.w700,
            fontSize: 18,
            letterSpacing: 0.1,
          ),
          unselectedLabelStyle: GoogleFonts.inter(
            fontWeight: FontWeight.w500,
            fontSize: 14,
            letterSpacing: 0.1,
          ),
          tabs: const [
            Tab(text: "Sales"),
            Tab(text: "Returns"),
            Tab(text: "Credit"),
            Tab(text: "Payments"),
          ],
        ),
      ),

      body: LayoutBuilder(
        builder: (context, constraints) {
          bool isLargeScreen = constraints.maxWidth > 900;

          if (isLargeScreen) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 4,
                ),
                child: _isBodyRefreshing
                    ? const SkeletonScreen(
                        itemCount: 5,
                        showHeader: true,
                        showTopSummary: true,
                      )
                    : _buildWeb(customer, totalDue, totalCredit, isLargeScreen),
              ),
            );
          }

          return NotificationListener<UserScrollNotification>(
            onNotification: (notification) {
              if (notification.direction == ScrollDirection.reverse) {
                if (_isExpanded) {
                  Future.microtask(() {
                    if (mounted) {
                      setState(() {
                        _isExpanded = false;
                      });
                    }
                  });
                }
              }
              return false;
            },
            child: _isBodyRefreshing
                ? const SkeletonScreen(
                    itemCount: 5,
                    showHeader: true,
                    showTopSummary: true,
                  )
                : _buildMobile(customer, totalDue, totalCredit, isLargeScreen),
          );
        },
      ),
      floatingActionButtonLocation: isLargeScreen
          ? FloatingActionButtonLocation.startFloat
          : FloatingActionButtonLocation.endFloat,
      floatingActionButton: () {
        switch (_tabController.index) {
          case 0:
            if (_customerAccount!["sales"].isEmpty) return null;
            return FloatingActionButton.extended(
              key: const ValueKey('fab_create_sale'),
              onPressed: () {
                final customer = _customerAccount!["customer"];
                final route = AddNewSale.routeName(_user!.companyName);
                final extraData = {"user": widget.user, "customer": customer};

                if (kIsWeb) {
                  context.go(route, extra: extraData);
                } else {
                  context.push(route, extra: extraData);
                }
              },
              backgroundColor: ColorTheme.color.warehouseBackgroundColor,
              icon: const Icon(Icons.add, color: Colors.white),
              label: googleInterText(
                "Create Sale",
                fontSize: 16,
                color: Colors.white,
              ),
            );

          case 3:
            return FloatingActionButton.extended(
              key: const ValueKey('fab_settle'),
              onPressed: () async {
                final route = SettlementScreen.routeName(
                  widget.user.companyName,
                  widget.customerId,
                );

                final extraData = {
                  "customer": _customerAccount!["customer"],
                  "totalDue": (_customerAccount!["totalDue"] ?? 0).toDouble(),
                  "totalCredit": (_customerAccount!["totalCredit"] ?? 0)
                      .toDouble(),
                  "webUri": webUri,
                };

                if (kIsWeb) {
                  context.go(route, extra: extraData);
                } else {
                  final result = await context.push(route, extra: extraData);

                  if (result == true) {
                    _loadCustomerAccount();
                  }
                }
              },
              backgroundColor: ColorTheme.color.warehouseBackgroundColor,
              icon: const Icon(
                Icons.account_balance_wallet,
                color: Colors.white,
              ),
              label: googleInterText(
                "Settle",
                fontSize: 16,
                color: Colors.white,
              ),
            );

          default:
            return null;
        }
      }(),
    );
  }
}

Widget buildStatCardDetail(
  String title,
  String value,
  IconData icon,
  Color color, {
  bool isLarge = false,
  bool showBadge = true,
}) {
  return Card(
    color: ColorTheme.color.whiteColor,
    elevation: isLarge ? 6 : 3,
    shadowColor: color.withOpacity(0.2),
    clipBehavior: Clip.antiAlias, // ✅ Prevents overflow
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(isLarge ? 16 : 12),
    ),
    child: Padding(
      padding: EdgeInsets.all(isLarge ? 20 : 16),
      child: Row(
        // ✅ Row layout prevents vertical overflow
        children: [
          /// Left: Icon & Text
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                googleInterText(
                  title,
                  fontSize: isLarge ? 14 : 12,
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w500,
                ),
                SizedBox(height: isLarge ? 6 : 4),
                FittedBox(
                  // ✅ Scales large numbers perfectly
                  child: googleInterText(
                    value,
                    fontSize: isLarge ? 32 : 20,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
              ],
            ),
          ),

          /// Right: Icon badge
          if (showBadge)
            Container(
              padding: EdgeInsets.all(isLarge ? 12 : 8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: isLarge ? 24 : 20),
            )
          else
            Icon(icon, color: color, size: isLarge ? 28 : 24),
        ],
      ),
    ),
  );
}
