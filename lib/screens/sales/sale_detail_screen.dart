// screens/sales/sale_detail_screen.dart
import 'package:business_inventory_app/utils/space_widget_utils.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../api/controllers/sales_controller_api.dart';
import '../../api/model/login_model_api.dart';
import '../../api/model/sales_model_api.dart';
import '../../globals_variables.dart';
import '../../utils/code/sales_fun_code.dart';
import '../../utils/fonts/google_fonts_utils.dart';
import '../../utils/form/appTextButton_form.dart';
import '../../utils/theme/color/color_theme.dart';
import '../session/user_session.dart';
import 'edit_sale_screen.dart'; //   Add this import
import 'invoice/invoice_pdf.dart';
import 'invoice/invoice_preview_screen.dart';
import 'sales_return_screen.dart';

class SaleDetailScreen extends StatefulWidget {
  final LoginModelApi user;
  final SaleModelApi sale;

  const SaleDetailScreen({super.key, required this.user, required this.sale});

  static String routeName(String companyName, String saleId) =>
      '/$companyName/sales/$saleId';
  static String routePath(String companyName) => '/$companyName/sales/:saleId';

  @override
  State<SaleDetailScreen> createState() => _SaleDetailScreenState();
}

class _SaleDetailScreenState extends State<SaleDetailScreen> {
  LoginModelApi? _user;
  late SaleModelApi _currentSale;

  bool? isRefreshing;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    _user = widget.user;
    _loadSale();
  }

  Future<void> _loadSale() async {
    _user = UserSession.instance.value;
    _currentSale = widget.sale;
    _refreshSale();
  }

  Future<void> _refreshSale() async {
    setState(() {
      isRefreshing = true;
      errorMessage = null;
    });

    try {
      final freshSale = await SalesControllersApi().fetchSaleById(
        context: context,
        saleId: _currentSale.id!,
        webUri: webUri,
      );

      if (!mounted) return;

      if (freshSale != null) {
        setState(() {
          _currentSale = freshSale;
          isRefreshing = false;
        });
      } else {
        setState(() {
          isRefreshing = false;
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isRefreshing = false;
      });

      if (e.toString().contains('SESSION_EXPIRED')) {
        return;
      }

      setState(() {
        errorMessage = e.toString();
      });

      debugPrint('Error refreshing sale: $e');
    }
  }

  Future<void> _confirmCancelSale(SaleModelApi sale) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: googleInterText("Cancel Sale?"),
          content: Text(
            "Are you sure you want to cancel invoice #${sale.invoiceNo}?\n\n"
            "This will restock inventory and deduct revenue.",
          ),
          actions: [
            Row(
              children: [
                Expanded(
                  child: AppTextButton(
                    buttonText: 'No',
                    onPressed: () => Navigator.pop(dialogContext, false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AppTextButton(
                    buttonText: 'Yes, Cancel',
                    gradientColors: [
                      ColorTheme.color.deleteColor,
                      ColorTheme.color.deleteColorDark,
                    ],
                    onPressed: () =>
                        Navigator.pop(dialogContext, true), // ONLY close dialog
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    await _cancelSale(sale);
  }

  Future<void> _cancelSale(SaleModelApi sale) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    final success = await SalesControllersApi().cancelSale(
      context: context,
      webUri: webUri,
      saleId: sale.id!,
    );

    Navigator.pop(context);

    if (!success) return;

    /// IMPORTANT: FETCH FRESH SALE FROM SERVER
    final freshSale = await SalesControllersApi().fetchSaleById(
      context: context,
      saleId: sale.id!,
      webUri: webUri,
    );

    if (freshSale != null && mounted) {
      setState(() {
        _currentSale = freshSale;
      });

      SalesNotifier.notify();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Sale cancelled successfully"),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  bool _canEditSale(SaleModelApi sale) {
    final createdTime = sale.createdAt ?? sale.invoiceDate;

    if (createdTime == null) return false;

    final now = DateTime.now();
    final difference = now.difference(createdTime);

    return difference.inDays <= 1.5;
  }

  void _showEditBlockedDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: googleInterText("Edit Not Allowed", fontWeight: FontWeight.w600),
        content: const Text(
          "Sales can only be edited within 36 hours of creation.\nEdits are not allowed afterward.\n\n",
          textAlign: TextAlign.start,
        ),
        actions: [
          AppTextButton(
            buttonText: 'OK',
            onPressed: () {
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }

  void _showEditDialog() async {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: googleInterText("Edit & Return", fontWeight: FontWeight.w600),
        content: const Text(
          "You can edit and return the items in sale invoice.\n\n",
          textAlign: TextAlign.start,
        ),
        actions: [
          Row(
            children: [
              Expanded(
                flex: 5,
                child: AppTextButton(
                  buttonText: 'Return',
                  gradientColors: [
                    ColorTheme.color.warehouseBackgroundColor,
                    ColorTheme.color.warehouseBackgroundColor,
                  ],
                  onPressed: () async {
                    Navigator.pop(context);

                    if (kIsWeb) {
                      context.go(
                        SalesReturnScreen.routeName(
                          widget.user.companyName,
                          _currentSale.id!,
                        ),
                        extra: {'user': widget.user, 'sale': _currentSale},
                      );

                      await _refreshSale();
                    } else {
                      final result = await context.push(
                        SalesReturnScreen.routeName(
                          widget.user.companyName,
                          _currentSale.id!,
                        ),
                        extra: {'user': widget.user, 'sale': _currentSale},
                      );

                      if (result == true) {
                        await _refreshSale();
                      }
                    }
                  },
                ),
              ),
              // const SizedBox(width: 10),
              // Expanded(flex: 5, child: editButtonSaleInvoice()),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeroSection(bool isLargeScreen, {double? height}) {
    return Container(
      width: double.infinity,
      height: height,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            ColorTheme.color.warehouseBackgroundColor,
            ColorTheme.color.warehouseBackgroundColor.withOpacity(0.8),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        children: [
          Container(
            width: isLargeScreen ? 150 : 100,
            height: isLargeScreen ? 150 : 100,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Center(
              child: googleInterText(
                "I", //   Use _currentSale
                fontSize: isLargeScreen ? 76 : 48,
                fontWeight: FontWeight.bold,
                color: ColorTheme.color.warehouseBackgroundColor,
              ),
            ),
          ),
          SizedBox(height: 26),
          googleInterText(
            "${_currentSale.invoiceNo}",
            fontSize: 30,
            fontWeight: FontWeight.bold,
            color: Colors.white,
            textAlign: TextAlign.center,
          ),
          // const SizedBox(height: 8),
          // Container(
          //   padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          //   decoration: BoxDecoration(
          //     color: Colors.white.withOpacity(0.2),
          //     borderRadius: BorderRadius.circular(20),
          //   ),
          //   child: Text(
          //     _product.type,
          //     style: const TextStyle(
          //       color: Colors.white,
          //       fontSize: 14,
          //       fontWeight: FontWeight.w500,
          //     ),
          //   ),
          // ),
        ],
      ),
    );
  }

  Widget leftPart() {
    return Column(
      children: [
        buildSectionCard(
          title: 'Business Information',
          children: [
            _buildDetailRow('Business Name', _currentSale.businessName),
            if (_currentSale.businessAddress != null)
              _buildDetailRow('Address', _currentSale.businessAddress!),
            if (_currentSale.businessDescription != null)
              _buildDetailRow('Deals in', _currentSale.businessDescription!),
            if (_currentSale.gstin != null)
              _buildDetailRow('GSTIN', _currentSale.gstin!),
            if (_currentSale.partyPAN != null)
              _buildDetailRow('PAN', _currentSale.partyPAN!),
            if (_currentSale.partyMobileNo != null)
              _buildDetailRow('Phone', _currentSale.partyMobileNo!),
            if (_currentSale.businessState != null) ...[
              SizedBox(height: 4),
              _buildDetailRow('State', _currentSale.businessState!),
            ],
            if (_currentSale.placeOfSupply != null) ...[
              SizedBox(height: 4),
              _buildDetailRow('Place of Supply', _currentSale.placeOfSupply!),
            ],
          ],
        ),

        SizedBox(height: 16),
      ],
    );
  }

  Widget rightPart() {
    return Column(
      children: [
        if (_currentSale.status.toLowerCase() == "cancelled")
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.red.shade300),
            ),
            child: Row(
              children: [
                Icon(Icons.cancel, color: Colors.red.shade700),
                const SizedBox(width: 10),
                Expanded(
                  child: googleInterText(
                    "This invoice has been cancelled.\nInventory has been restored.",
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.red.shade700,
                  ),
                ),
              ],
            ),
          ),
        buildSectionCard(
          title: 'Customer Information',
          children: [
            _buildDetailRow('Billed To', _currentSale.billedTo),
            if (_currentSale.customerPhone != null)
              _buildDetailRow('Phone', _currentSale.customerPhone!),
            if (_currentSale.customerEmail != null)
              _buildDetailRow('Email', _currentSale.customerEmail!),
            if (_currentSale.customerAddress != null)
              _buildDetailRow('Address', _currentSale.customerAddress!),
            if (_currentSale.customerGSTIN != null)
              _buildDetailRow('GSTIN', _currentSale.customerGSTIN!),
          ],
        ),

        SizedBox(height: 16),

        // Items Card
        buildSectionCard(
          title: 'Items (${_currentSale.items.length})',
          children: [
            ListView.separated(
              shrinkWrap: true,
              physics: NeverScrollableScrollPhysics(),
              itemCount: _currentSale.items.length,
              separatorBuilder: (context, index) => Divider(),
              itemBuilder: (context, index) {
                final item = _currentSale.items[index];
                return Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: googleInterText(
                              '${item.srNo}. ${item.description}',
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          googleInterText(
                            '₹${item.amount.toStringAsFixed(2)}',
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.green.shade700,
                          ),
                        ],
                      ),
                      SizedBox(height: 4),
                      Row(
                        children: [
                          googleInterText(
                            'Qty: ${item.quantity} ${item.unit}',
                            fontSize: 14,
                            color: Colors.grey.shade600,
                          ),
                          SizedBox(width: 16),
                          googleInterText(
                            '@ ₹${item.costRate.toStringAsFixed(2)}',
                            fontSize: 14,
                            color: Colors.grey.shade600,
                          ),
                        ],
                      ),
                      if (item.hsnSacCode != null)
                        googleInterText(
                          'HSN: ${item.hsnSacCode}',
                          fontSize: 12,
                          color: Colors.grey.shade500,
                        ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),

        SizedBox(height: 16),

        // Totals Card
        buildSectionCard(
          title: 'Billing Summary',
          children: [
            _buildTotalRow('Subtotal', _currentSale.subtotal),

            _buildTotalRow('CGST', _currentSale.totalCGST),

            _buildTotalRow('SGST', _currentSale.totalSGST),

            const Divider(thickness: 2),

            _buildTotalRow(
              'Grand Total',
              _currentSale.grandTotal,
              isGrandTotal: true,
            ),

            /// 🔥 CREDIT USED (ADD THIS)
            if ((_currentSale.storeCreditUsed) > 0)
              _buildTotalRow(
                'Credit Used',
                _currentSale.storeCreditUsed,
                color: Colors.blue.shade700,
              ),

            /// Returned Amount
            if (_currentSale.totalReturnedAmount > 0)
              _buildTotalRow(
                'Returned Amount',
                _currentSale.totalReturnedAmount,
                color: Colors.orange,
              ),

            /// Net Sale
            if (_currentSale.totalReturnedAmount > 0)
              _buildTotalRow(
                'Net Sale',
                _currentSale.grandTotal - _currentSale.totalReturnedAmount,
                color: Colors.blue,
              ),

            const Divider(),

            /// Paid
            _buildTotalRow(
              'Paid Amount',
              _currentSale.paidAmount,
              color: Colors.green,
            ),

            /// Due
            _buildTotalRow(
              'Due Amount',
              _currentSale.dueAmount,
              color: Colors.red,
            ),
          ],
        ),
        SizedBox(height: 16),

        // Payment Info Card
        buildSectionCard(
          title: 'Payment Information',
          children: [
            _buildDetailRowPayment('Status', _currentSale.status),
            _buildDetailRowPayment('Payment', _currentSale.paymentStatus),
            _buildDetailRowPayment(
              'Method',
              _currentSale.paymentMethod ?? 'N/A',
            ),
            _buildDetailRowPayment(
              'Sale Date',
              '${_currentSale.createdAt!.day}/${_currentSale.createdAt!.month}/${_currentSale.createdAt!.year}',
            ),
            if (_currentSale.status == "Cancelled" &&
                _currentSale.cancelledAt != null)
              _buildDetailRowPayment(
                'Cancelled Date',
                '${_currentSale.cancelledAt!.day}/${_currentSale.cancelledAt!.month}/${_currentSale.cancelledAt!.year}',
              ),
          ],
        ),

        if (_currentSale.notes != null && _currentSale.notes!.isNotEmpty) ...[
          SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: buildSectionCard(
              title: 'Notes',
              children: [
                googleInterText(
                  _currentSale.notes!,
                  fontSize: 14,
                  color: Colors.grey.shade700,
                ),
              ],
            ),
          ),
        ],

        sizedBoxH15(),

        //   UPDATED EDIT BUTTON
        if (_currentSale.status.toLowerCase() != "cancelled")
          Padding(
            padding: EdgeInsetsGeometry.symmetric(horizontal: 3),
            child: Row(
              children: [
                Expanded(
                  child: buttonWithIcon(
                    "Cancel Bill",
                    Icon(Icons.cancel_rounded),
                    gradientColors: ColorTheme.color.cancelButtonColor,
                    onPressed: () => _confirmCancelSale(_currentSale),
                  ),
                ),
                SizedBox(width: 7),
                Expanded(
                  child: AppTextButton(
                    buttonText: 'Edit & Return',
                    onPressed: _showEditDialog,
                  ),
                ),
              ],
            ),
          ),

        sizedBoxH20(),
      ],
    );
  }

  Widget _buildViewWeb(bool isLargeScreen) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Expanded(
          flex: 5,
          child: MediaQuery.removePadding(
            context: context,
            removeTop: true,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.start, // important
                children: [
                  _buildHeroSection(height: 350, isLargeScreen),
                  SizedBox(height: 20),
                  leftPart(),
                ],
              ),
            ),
          ),
        ),

        const SizedBox(width: 24),

        Expanded(
          flex: 5,
          child: SingleChildScrollView(
            child: Padding(
              padding: EdgeInsetsGeometry.only(top: 10),
              child: rightPart(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMobileView(bool isLargeScreen) {
    return SingleChildScrollView(
      physics: AlwaysScrollableScrollPhysics(), //   Allow pull to refresh
      padding: EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [leftPart(), rightPart()],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<LoginModelApi?>(
      valueListenable: UserSession.instance,
      builder: (context, user, _) {
        if (user == null) {
          Future.microtask(() {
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
    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isLargeScreen = constraints.maxWidth > 900;

        return Scaffold(
          backgroundColor: const Color(0xFFF3F4F6),
          appBar: AppBar(
            backgroundColor: ColorTheme.color.warehouseBackgroundColor,
            title: googleInterText(
              "Invoice #${_currentSale.invoiceNo}", //   Use _currentSale
              color: ColorTheme.color.textWhiteColor,
              fontWeight: FontWeight.w700,
              fontSize: 24,
            ),
            iconTheme: const IconThemeData(color: Colors.white),
            elevation: 6,
            centerTitle: true,
            actions: [
              IconButton(
                icon: Icon(Icons.print),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => InvoicePreviewScreen(
                        user: widget.user,
                        sale: _currentSale, //   Use _currentSale
                      ),
                    ),
                  );
                },
              ),

              IconButton(
                icon: Icon(Icons.downloading_outlined),
                tooltip: 'Share Invoice',
                onPressed: () async {
                  try {
                    showDialog(
                      context: context,
                      barrierDismissible: false,
                      builder: (context) =>
                          Center(child: CircularProgressIndicator()),
                    );

                    await InvoicePdfGenerator.generateAndShareInvoice(
                      _currentSale,
                    );

                    if (context.mounted) Navigator.pop(context);
                  } catch (e) {
                    if (context.mounted) Navigator.pop(context);

                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Error sharing invoice: $e'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  }
                },
              ),
            ],
          ),
          body: RefreshIndicator(
            onRefresh: _refreshSale, //   Pull to refresh
            child: isLargeScreen
                ? _buildViewWeb(isLargeScreen)
                : _buildMobileView(isLargeScreen),
          ),
        );
      },
    );
  }

  Widget editButtonSaleInvoice() {
    final canEdit =
        _canEditSale(_currentSale) &&
        _currentSale.status.toLowerCase() != "cancelled";

    return AppTextButton(
      buttonText: 'Edit Invoice',

      gradientColors: canEdit
          ? [
              ColorTheme.color.warehouseBackgroundColor,
              ColorTheme.color.warehouseBackgroundColor,
            ]
          : [Colors.grey, Colors.grey],

      onPressed: () async {
        if (_currentSale.status.toLowerCase() == "cancelled") {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Cancelled sales cannot be edited"),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }

        if (!_canEditSale(_currentSale)) {
          Navigator.pop(context); // Close the edit & return dialog
          _showEditBlockedDialog();
          return;
        }

        final updatedSale = await Navigator.push<SaleModelApi>(
          context,
          MaterialPageRoute(
            builder: (_) =>
                EditSaleScreen(user: widget.user, sale: _currentSale),
          ),
        );

        if (updatedSale != null && mounted) {
          setState(() => _currentSale = updatedSale);

          SalesNotifier.notify();

          await _refreshSale();
        }
      },
    );
  }

  Widget _buildDetailRowPayment(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          googleInterText(label, fontSize: 14, color: Colors.grey.shade600),
          googleInterText(value, fontSize: 14, fontWeight: FontWeight.w500),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: googleInterText(
              label,
              fontSize: 14,
              color: Colors.grey.shade600,
            ),
          ),
          Expanded(
            flex: 3,
            child: googleInterText(
              value,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTotalRow(
    String label,
    double value, {
    bool isGrandTotal = false,
    Color? color,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          googleInterText(
            label,
            fontSize: isGrandTotal ? 18 : 16,
            fontWeight: isGrandTotal ? FontWeight.bold : FontWeight.normal,
          ),
          googleInterText(
            '₹${value.toStringAsFixed(2)}',
            fontSize: isGrandTotal ? 18 : 16,
            fontWeight: isGrandTotal ? FontWeight.bold : FontWeight.normal,
            color:
                color ?? (isGrandTotal ? Colors.green.shade700 : Colors.black),
          ),
        ],
      ),
    );
  }
}

Widget buildSectionCard({
  required String title,
  required List<Widget> children,
}) {
  return Card(
    elevation: 3,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    child: Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          googleInterText(
            title,
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: ColorTheme.color.warehouseBackgroundColor,
          ),
          SizedBox(height: 12),
          ...children,
        ],
      ),
    ),
  );
}
