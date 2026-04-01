import 'package:business_inventory_app/screens/customer/return_invoice/return_invoice_preview_screen.dart';
import 'package:business_inventory_app/screens/sales/sale_detail_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:go_router/go_router.dart';

import '../../api/controllers/customer_controllers_api.dart';
import '../../api/controllers/product_controllers_api.dart';
import '../../api/controllers/sales_controller_api.dart';
import '../../api/model/login_model_api.dart';
import '../../api/model/product_model_api.dart';
import '../../api/model/sales_model_api.dart';
import '../../globals_variables.dart';
import '../../utils/code/build_code.dart';
import '../../utils/code/text_code.dart';
import '../../utils/fonts/google_fonts_utils.dart';
import '../../utils/form/appTextButton_form.dart';
import '../../utils/form/textForm_form.dart';
import '../../utils/space_widget_utils.dart';
import '../../utils/theme/color/color_theme.dart';
import '../product/weight/weight_input_field.dart';

class SalesReturnScreen extends StatefulWidget {
  final LoginModelApi user;
  final SaleModelApi sale;
  const SalesReturnScreen({super.key, required this.user, required this.sale});

  static String routeName(String companyName, String saleId) =>
      '/$companyName/sales/$saleId/sale-return';
  @override
  State<SalesReturnScreen> createState() => _SalesReturnScreenState();
}

class _SalesReturnScreenState extends State<SalesReturnScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _customerNameController = TextEditingController();
  final TextEditingController _customerPhoneController =
      TextEditingController();
  final TextEditingController _customerEmailController =
      TextEditingController();
  final TextEditingController _customerAddressController =
      TextEditingController();
  final TextEditingController _customerGSTINController =
      TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  final TextEditingController _paidAmountController = TextEditingController();

  // API Controllers
  final ProductControllersApi _productControllerApi = ProductControllersApi();
  final SalesControllersApi _salesControllerApi = SalesControllersApi();
  final CustomerControllersApi _customerControllerApi =
      CustomerControllersApi();

  List<Map<String, dynamic>> _selectedItems = [];
  List<ProductModelApi> _availableProducts = [];
  List<ReturnItemUiModel> _returnedItems = [];
  List<Map<String, dynamic>> _customers = [];
  Map<String, dynamic>? _customerAccount;

  ProductModelApi? selectedProduct;

  String selectedUnit = 'pieces';
  String paymentMethod = 'Cash';
  String paymentStatus = 'Unpaid';
  String? selectedReturnMode;
  String? _selectedCustomerId;
  // values: "refund" or "store_credit"

  double sellingPrice = 0.0;
  double _returnSubtotal = 0.0;
  double _returnCGST = 0.0;
  double _returnSGST = 0.0;
  double _returnGST = 0.0;
  double _returnTotal = 0.0;
  double _returnQuantity = 0.0;
  double _currentDue = 0;

  double get _saleDue => _currentDue;
  double get _returnAmount => _returnTotal;

  bool showRefundPaymentSection = false;
  bool isUpdatingSale = false;
  bool isConfirmPressed = false;

  @override
  void initState() {
    super.initState();

    _currentDue = widget.sale.dueAmount;

    if (widget.sale.customerId != null) {
      _selectedCustomerId = widget.sale.customerId;
    }

    _loadUserData();
    _loadProducts();
    _loadPreviousReturns();
  }

  Future<void> _loadProducts() async {
    try {
      final products = await _productControllerApi.fetchProducts(context);
      setState(() {
        _availableProducts = products;
      });
      //   Load existing sale data AFTER products are loaded
      _loadExistingSaleData();
    } catch (e) {
      debugPrint('Error loading products: $e');
    }
  }

  void _loadExistingSaleData() {
    _customerNameController.text = widget.sale.billedTo;
    _customerPhoneController.text =
        widget.sale.customerPhone?.replaceFirst('+91', '') ?? '';
    _customerEmailController.text = widget.sale.customerEmail ?? '';
    _customerAddressController.text = widget.sale.customerAddress ?? '';
    _customerGSTINController.text = widget.sale.customerGSTIN ?? '';
    _notesController.text = widget.sale.notes ?? '';

    _paidAmountController.text = widget.sale.paidAmount.toString();

    _selectedItems = widget.sale.items.map<Map<String, dynamic>>((item) {
      // Try to find the product in available products
      final product = _availableProducts.firstWhere(
        (p) => p.id == item.productId,
        orElse: () => ProductModelApi.fromSaleItem(
          productId: item.productId,
          description: item.description,
          unit: item.unit,
          costRate: item.costRate,
          quantity: item.quantity,
          cgstRate: item.cgstRate,
          sgstRate: item.sgstRate,
          hsnSacCode: item.hsnSacCode,
          companyName: widget.user.companyName,
        ),
      );

      return <String, dynamic>{
        'productId': item.productId,
        'quantity': item.quantity,
        'description': item.description,
        'sellingPrice': item.costRate,
        'product': product,
      };
    }).toList();

    //_calculateTotals();
  }

  Future<void> _loadUserData() async {
    final pref = await SharedPreferences.getInstance();
    final userJson = pref.getString('user');
    if (userJson != null) {
      // final decodedUser = jsonDecode(userJson);
      setState(() {});
    }
  }

  double _getRemainingQty(SaleItemModelApi item) {
    final alreadyReturned = item.returnedQuantity;

    double locallyAddedQty = 0;

    for (var entry in _returnedItems) {
      if (entry.saleItem.productId == item.productId && !entry.locked) {
        locallyAddedQty += entry.quantity;
      }
    }

    return item.quantity - alreadyReturned - locallyAddedQty;
  }

  // Future<void> _loadSale() async {
  //   final sale = await _salesControllerApi.fetchSaleById(
  //     context: context,
  //     saleId: widget.sale.id!,
  //     webUri: webUri,
  //   );

  //   setState(() {
  //     _currentSale = sale;
  //   });
  // }

  Future<void> _loadPreviousReturns() async {
    final returns = await _salesControllerApi.fetchSaleReturns(
      context: context,
      saleId: widget.sale.id!,
      webUri: webUri,
    );

    List<ReturnItemUiModel> previousItems = [];

    for (var saleReturn in returns) {
      for (var item in saleReturn.items) {
        final originalSaleItem = widget.sale.items.firstWhere(
          (s) => s.productId == item.productId,
        );

        previousItems.add(
          ReturnItemUiModel(
            saleItem: originalSaleItem,
            quantity: item.quantity,
            locked: true,
            returnDate: saleReturn.createdAt,
          ),
        );
      }
    }

    setState(() {
      _returnedItems = previousItems;
    });
  }

  void _showReturnItemDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: googleInterText("Select Item to Return"),
          content: SizedBox(
            width: MediaQuery.of(context).size.width > 970
                ? MediaQuery.of(context).size.width * 0.35
                : MediaQuery.of(context).size.width * 0.9,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxHeight: 400, // Prevent overflow
              ),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: widget.sale.items.length,
                itemBuilder: (context, index) {
                  final item = widget.sale.items[index];
                  final remainingQty = _getRemainingQty(item);

                  if (remainingQty <= 0) return const SizedBox();

                  return Card(
                    elevation: 1,
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    child: ListTile(
                      title: googleInterText(
                        item.description,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                      subtitle: googleInterText(
                        "Sold: ${item.quantity} ${item.unit}\nRemaining: $remainingQty",
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                      ),
                      trailing: Icon(
                        Icons.arrow_forward_ios,
                        size: 16,
                        color: ColorTheme.color.warehouseBackgroundColor,
                      ),
                      onTap: () {
                        Navigator.pop(context);
                        _askQuantity(item, remainingQty);
                      },
                    ),
                  );
                },
              ),
            ),
          ),
          actions: [
            AppTextButton(
              onPressed: () => Navigator.pop(context),
              gradientColors: ColorTheme.color.cancelButtonColor,
              buttonText: 'Cancel',
            ),
          ],
        );
      },
    );
  }

  double quantity = 1.0;

  void _askQuantity(SaleItemModelApi item, double remainingQty) {
    TextEditingController quantityController = TextEditingController(text: '1');
    double quantity = 0;

    bool isWeightUnit(String unit) {
      const weightUnits = [
        "kg",
        "g",
        "gram",
        "kilogram",
        "mg",
        "litre",
        "liter",
        "ml",
        "millilitre",
        "milliliter",
      ];
      return weightUnits.contains(unit.toLowerCase());
    }

    String formatQuantity(double qty, String unit) {
      if (isWeightUnit(unit)) {
        // Show decimal for weight units (only if needed)
        return qty.toStringAsFixed(qty == qty.toInt() ? 0 : 2);
      } else {
        // Show whole number for pieces
        return qty.toInt().toString();
      }
    }

    final quantityFocusNode = FocusNode();
    bool isFirstFocus = true;

    quantityFocusNode.addListener(() {
      if (quantityFocusNode.hasFocus &&
          isFirstFocus &&
          quantityController.text == '1') {
        quantityController.clear();
        isFirstFocus = false;
      }
    });

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: googleInterText("Return ${item.description}"),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  googleInterText(
                    "Total Sold: ${item.quantity} ${item.unit}",
                    fontSize: 14,
                  ),
                  googleInterText(
                    "Remaining: $remainingQty ${item.unit}",
                    fontSize: 14,
                  ),
                  const SizedBox(height: 16),

                  // 🔹 Weight UI
                  if (isWeightUnit(item.unit))
                    WeightInputField(
                      onWeightChanged: (val) {
                        setDialogState(() {
                          quantity = val; // always in KG internally
                        });
                      },
                      onUnitChanged: (unit) {
                        setDialogState(() {
                          selectedUnit = unit; // usually "kg"
                        });
                      },
                    )
                  else
                    textFormField(
                      quantityController,
                      focusNode: quantityFocusNode,
                      hintText: selectedProduct != null
                          ? 'Available: ${formatQuantity(selectedProduct!.stock, selectedProduct!.unit)} ${selectedProduct!.unit}'
                          : 'Enter quantity',
                      suffixText: selectedProduct?.unit ?? '',
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      onChanged: (value) {
                        if (value.isEmpty) {
                          quantity = 1.0;
                        } else {
                          quantity = double.tryParse(value) ?? 1.0;
                        }
                      },
                      onEditingComplete: () {
                        if (quantityController.text.isEmpty) {
                          setDialogState(() {
                            quantityController.text = '1';
                            quantity = 1.0;
                            isFirstFocus = true;
                          });
                        } else {
                          if (selectedProduct != null &&
                              !isWeightUnit(selectedProduct!.unit)) {
                            final roundedQty = quantity.round().toDouble();
                            if (roundedQty != quantity) {
                              setDialogState(() {
                                quantity = roundedQty;
                                quantityController.text = roundedQty
                                    .toInt()
                                    .toString();
                              });
                            }
                          }
                        }
                      },
                      (value) {
                        if (value == null || value.isEmpty) {
                          return 'Enter Quantity';
                        }

                        final qty = double.tryParse(value);
                        if (qty == null || qty <= 0) {
                          return 'Must be > 0';
                        }

                        if (selectedProduct != null &&
                            qty > selectedProduct!.stock) {
                          return 'Max: ${formatQuantity(selectedProduct!.stock, selectedProduct!.unit)} ${selectedProduct!.unit}';
                        }

                        return null;
                      },
                    ),

                  const SizedBox(height: 10),

                  // 🔹 Help Box
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isWeightUnit(item.unit)
                              ? Icons.scale
                              : Icons.format_list_numbered,
                          size: 16,
                          color: Colors.blue,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            isWeightUnit(item.unit)
                                ? "Enter decimal value (e.g. 0.25)"
                                : "Only whole numbers allowed",
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              actions: [
                Row(
                  children: [
                    Expanded(
                      child: AppTextButton(
                        onPressed: () => Navigator.pop(context),
                        gradientColors: ColorTheme.color.cancelButtonColor,
                        buttonText: 'Cancel',
                      ),
                    ),

                    const SizedBox(width: 10),
                    Expanded(
                      child: AppTextButton(
                        onPressed: () {
                          if (quantity <= 0 || quantity > remainingQty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text("Invalid return quantity"),
                              ),
                            );
                            return;
                          }

                          setState(() {
                            /// ALWAYS ADD A NEW RETURN ITEM
                            _returnedItems.add(
                              ReturnItemUiModel(
                                saleItem: item,
                                quantity: quantity,
                                locked: false,
                                returnDate: DateTime.now(),
                              ),
                            );

                            _calculateReturnTotals();
                          });

                          Navigator.pop(context);
                        },
                        buttonText: "Add",
                      ),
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

  Widget _buildTotalRow(
    String label,
    dynamic value, {
    bool isBold = false,
    bool isQuantity = false,
    Color? color,
    double? fontSize,
  }) {
    String displayValue;
    if (value is num) {
      displayValue = isQuantity
          ? value.toStringAsFixed(0)
          : '₹${value.toStringAsFixed(2)}';
    } else {
      displayValue = value.toString();
    }

    final textStyle = TextStyle(
      fontSize: isBold ? 18 : 14,
      fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
      color: color ?? (isBold ? Colors.green.shade700 : Colors.black),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            // Give label flexible space
            child: Text(
              label,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
          Flexible(
            child: Text(
              displayValue,
              style: textStyle,
              textAlign: TextAlign.right,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Container textFieldHighLightView(String label, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(8),
        color: Colors.grey.shade100,
      ),
      child: Row(
        children: [
          Icon(icon),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 16, color: Colors.black),
            ),
          ),
        ],
      ),
    );
  }

  void _calculateReturnTotals() {
    final newReturnItems = _returnedItems.where((e) => !e.locked).toList();

    if (newReturnItems.isEmpty) {
      setState(() {
        _returnSubtotal = 0;
        _returnCGST = 0;
        _returnSGST = 0;
        _returnGST = 0;
        _returnTotal = 0;
        _returnQuantity = 0;
      });
      return;
    }

    double subtotal = 0;
    double cgst = 0;
    double sgst = 0;
    double qty = 0;

    for (var entry in newReturnItems) {
      final SaleItemModelApi item = entry.saleItem;
      final double quantity = entry.quantity;

      final amount = quantity * item.costRate;

      final cgstAmount = amount * item.cgstRate / 100;
      final sgstAmount = amount * item.sgstRate / 100;

      subtotal += amount;
      cgst += cgstAmount;
      sgst += sgstAmount;
      qty += quantity;
    }

    setState(() {
      _returnSubtotal = subtotal;
      _returnCGST = cgst;
      _returnSGST = sgst;
      _returnGST = cgst + sgst;
      _returnTotal = subtotal + _returnGST;
      _returnQuantity = qty;
    });
  }

  double get _adjustedAgainstDue =>
      _returnAmount <= _saleDue ? _returnAmount : _saleDue;

  double get _adjustedRefund =>
      _returnAmount > _saleDue ? _returnAmount - _saleDue : 0;

  double get _newDueAfterReturn =>
      _saleDue > _returnAmount ? _saleDue - _returnAmount : 0;

  Future<void> _confirmReturn() async {
    if (_returnedItems.isEmpty) {
      showAppSnackBar(context, "No return items selected");
      return;
    }

    final newItems = _returnedItems.where((entry) => !entry.locked).toList();

    if (newItems.isEmpty) {
      showAppSnackBar(context, "All items already returned");
      return;
    }

    try {
      setState(() => isUpdatingSale = true);

      /// 🔥 Prepare items
      final items = _returnedItems.where((entry) => !entry.locked).map((entry) {
        final item = entry.saleItem;

        return {"productId": item.productId, "quantity": entry.quantity};
      }).toList();

      /// 🔥 Customer logic
      final customerId = selectedReturnMode == "store_credit"
          ? _selectedCustomerId
          : widget.sale.customerId;

      /// 🔥 API CALL
      final result = await _salesControllerApi.createSaleReturn(
        context: context,
        saleId: widget.sale.id!,
        items: items,
        totalReturnAmount: _returnTotal,
        refundType: selectedReturnMode!,
        refundMethod: selectedReturnMode == "refund" ? paymentMethod : null,
        customerId: customerId,
        reason: _notesController.text.trim(),
        webUri: webUri,
      );

      /// ✅ SUCCESS
      if (result != null) {
        showAppSnackBar(
          context,
          "Return created successfully",
          backgroundColor: Colors.green,
        );

        await _loadPreviousReturns();

        /// 🔥 Fetch updated sale (important)
        final updatedSale = await _salesControllerApi.fetchSaleById(
          context: context,
          saleId: widget.sale.id!,
          webUri: webUri,
        );

        if (kIsWeb) {
          context.go(
            '/${widget.user.companyName}/returns/return-preview/${result.id}',
            extra: {
              "returnData": result,
              "saleData": updatedSale,
              "user": widget.user,
            },
          );
        } else {
          context.push(
            '/${widget.user.companyName}/returns/return-preview/${result.id}',
            extra: {
              "returnData": result,
              "saleData": updatedSale,
              "user": widget.user,
            },
          );
        }
      }
    } catch (e) {
      showAppSnackBar(context, "Return failed: $e");
    } finally {
      if (mounted) {
        setState(() => isUpdatingSale = false);
      }
    }
  }

  Future<void> _confirmReturnDialog() async {
    final confirm = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: googleInterText("Confirm Return?", fontWeight: FontWeight.w600),
        content: googleInterText(
          "Are you sure you want to process this return?\n\n",
          fontWeight: FontWeight.normal,
          fontSize: 14,
        ),
        actions: [
          Row(
            children: [
              Expanded(
                child: AppTextButton(
                  onPressed: () => Navigator.pop(context, false),
                  gradientColors: ColorTheme.color.cancelButtonColor,
                  buttonText: 'Cancel',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AppTextButton(
                  onPressed: isConfirmPressed
                      ? null
                      : () async {
                          Navigator.pop(context, true); // close dialog
                          await _confirmReturn();
                        },
                  gradientColors: [
                    ColorTheme.color.warehouseBackgroundColor,
                    ColorTheme.color.warehouseBackgroundColor,
                  ],
                  buttonText: 'Confirm',
                ),
              ),
            ],
          ),
        ],
      ),
    );

    if (confirm != true) return;
  }

  Widget paymentRefundInformation() {
    if (_customerAccount == null) return SizedBox();

    final totalCredit = _customerAccount!["totalCredit"] ?? 0;
    final totalDue = _customerAccount!["totalDue"] ?? 0;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.orange.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.orange.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          textFieldHighLight("Refund Information"),
          const SizedBox(height: 10),

          Row(
            children: [
              Icon(Icons.person, color: Colors.orange.shade700),
              const SizedBox(width: 8),
              Text(
                _customerNameController.text,
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ),

          const SizedBox(height: 10),

          _buildTotalRow("Customer Due", totalDue),
          _buildTotalRow('Refund', _returnAmount),
          const Divider(),

          _buildTotalRow(
            "Refund Balance",
            _returnAmount,
            // _adjustedRefund,
            color: Colors.green,
            isBold: true,
          ),

          const SizedBox(height: 10),

          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.orange.shade100,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.account_balance_wallet,
                  size: 18,
                  color: Colors.orange.shade800,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    "Return amount ₹${_returnAmount.toStringAsFixed(2)} to the customer.",
                    style: TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget paymentSelection() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.blue.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTotalRow("Return Amount", _returnAmount),

          _buildTotalRow("Previous Due", _saleDue),

          Divider(),

          if (_saleDue > 0)
            _buildTotalRow(
              "Adjusted Against Due",
              _adjustedAgainstDue,
              color: Colors.orange,
            ),

          if (_adjustedRefund > 0)
            _buildTotalRow(
              "Refund To Customer",
              _adjustedRefund,
              color: Colors.green,
              isBold: true,
              fontSize: 16,
            ),

          if (_newDueAfterReturn > 0)
            _buildTotalRow(
              "Due After Return",
              _newDueAfterReturn,
              color: Colors.red,
              isBold: true,
              fontSize: 16,
            ),

          if (_adjustedRefund > 0) ...[
            textFieldHighLight('Refund Payment Information'),
            sizedBoxH15(),
            customerDropdown(),
            sizedBoxH15(),

            Row(
              children: [
                Expanded(
                  child: buildDropdownField(
                    name: 'Refund Method',
                    hintText: 'Method',
                    value: paymentMethod,
                    items: const ['Cash', 'Card', 'UPI', 'Bank'],
                    onChanged: (value) {
                      setState(() {
                        paymentMethod = value!;
                      });
                    },
                  ),
                ),
              ],
            ),

            sizedBoxH15(),

            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green.shade200),
              ),
              child: Row(
                children: [
                  Icon(Icons.payments, color: Colors.green.shade700),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Refund amount: ₹${_adjustedRefund.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.green.shade700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _checkCustomerAccount() async {
    if (_selectedCustomerId == null) return;

    final account = await _customerControllerApi.getCustomerAccount(
      context: context,
      customerId: _selectedCustomerId!,
      webUri: webUri,
    );

    if (account != null) {
      setState(() {
        _customerAccount = account;
      });
    }
  }

  void _showCustomerSelectionDialog() async {
    final customers = await _customerControllerApi.fetchCustomerList(
      context: context,
      webUri: webUri,
    );

    showDialog(
      context: context,
      builder: (context) {
        List filtered = customers;

        TextEditingController searchController = TextEditingController();

        return StatefulBuilder(
          builder: (context, dialogSetState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: googleInterText("Select Customer"),
              content: SizedBox(
                width: 400,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    /// Search
                    textFormField(
                      searchController,
                      (value) => value!.isEmpty ? 'Enter Customer Name' : null,
                      hintText: "Search by name or phone",
                      prefixIcon: Icon(Icons.search),
                      onChanged: (value) {
                        dialogSetState(() {
                          filtered = customers.where((c) {
                            final name = (c["name"] ?? "")
                                .toString()
                                .toLowerCase();
                            final phone = (c["phone"] ?? "")
                                .toString()
                                .toLowerCase();

                            return name.contains(value.toLowerCase()) ||
                                phone.contains(value.toLowerCase());
                          }).toList();
                        });
                      },
                    ),
                    const SizedBox(height: 12),

                    /// Customer List
                    Expanded(
                      child: ListView.builder(
                        itemCount: filtered.length,
                        itemBuilder: (_, index) {
                          final customer = filtered[index];
                          return ListTile(
                            title: googleInterText(
                              customer["name"] ?? "",
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                            subtitle: googleInterText(
                              customer["phone"] ?? "",
                              fontSize: 12,
                              fontWeight: FontWeight.w400,
                            ),
                            onTap: () async {
                              Navigator.pop(context);
                              setState(() {
                                _selectedCustomerId = customer["_id"];
                                _customerNameController.text =
                                    customer["name"] ?? "";
                                _customerPhoneController.text =
                                    customer["phone"] ?? "";
                              });
                              await _checkCustomerAccount();
                            },
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 10),

                    /// Create Button
                    buttonWithIcon(
                      'Create Customer',
                      Icon(Icons.person_add),
                      onPressed: () {
                        Navigator.pop(context);
                        _showCreateCustomerDialog();
                      },
                      gradientColors: [
                        ColorTheme.color.warehouseBackgroundColor,
                        ColorTheme.color.warehouseBackgroundColor,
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

  Widget storeCreditInformation() {
    if (_customerAccount == null) return SizedBox();

    final totalCredit = _customerAccount!["totalCredit"] ?? 0;
    final totalDue = _customerAccount!["totalDue"] ?? 0;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.orange.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.orange.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          textFieldHighLight("Store Credit Information"),
          const SizedBox(height: 10),

          Row(
            children: [
              Icon(Icons.person, color: Colors.orange.shade700),
              const SizedBox(width: 8),
              Text(
                _customerNameController.text,
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ),

          const SizedBox(height: 10),

          _buildTotalRow("Customer Due", totalDue),
          _buildTotalRow("Existing Store Credit", totalCredit),
          _buildTotalRow('Credit After Return', _returnAmount),
          const Divider(),

          _buildTotalRow(
            "Credit Balance",
            totalCredit + _returnAmount,
            // _adjustedRefund,
            color: Colors.green,
            isBold: true,
          ),

          const SizedBox(height: 10),

          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.orange.shade100,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.account_balance_wallet,
                  size: 18,
                  color: Colors.orange.shade800,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    "Return amount ₹${_returnAmount.toStringAsFixed(2)} will be added to customer's store credit wallet.",
                    style: TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget creditSummary() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.blue.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTotalRow("Credit Amount", _returnAmount),
          _buildTotalRow("Previous Due", _saleDue),
          Divider(),
          if (_saleDue > 0)
            _buildTotalRow(
              "Adjusted Against Due",
              _adjustedAgainstDue,
              color: Colors.orange,
            ),

          if (_adjustedRefund > 0)
            _buildTotalRow(
              "Credit To Customer",
              _adjustedRefund,
              color: Colors.green,
              isBold: true,
              fontSize: 16,
            ),

          if (_newDueAfterReturn > 0)
            _buildTotalRow(
              "Credit After Return",
              _adjustedRefund > 0
                  ? _newDueAfterReturn
                  : _saleDue - _returnAmount,
              color: Colors.red,
              isBold: true,
              fontSize: 16,
            ),

          if (_adjustedRefund > 0) ...[
            textFieldHighLight('Credit Information'),
            sizedBoxH15(),

            customerDropdown(),

            sizedBoxH15(),

            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green.shade200),
              ),
              child: Row(
                children: [
                  Icon(Icons.payments, color: Colors.green.shade700),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Credit amount: ₹${_adjustedRefund.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.green.shade700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _showCreateCustomerDialog() {
    TextEditingController name = TextEditingController();
    TextEditingController phone = TextEditingController();

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: googleInterText("Create Customer"),
        content: SizedBox(
          width: MediaQuery.of(context).size.width > 970
              ? MediaQuery.of(context).size.width * 0.35
              : MediaQuery.of(context).size.width * 0.9,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              textFieldHighLight('Customer Name'),
              textFormField(name, prefixIcon: Icon(Icons.person), (value) {
                if (value == null || value.isEmpty) {
                  return 'Customer name is required';
                }
                return null;
              }, hintText: "Customer Name"),
              textFieldHighLight('Phone Number'),
              const SizedBox(height: 12),
              textFormField(
                phone,
                prefixIcon: Icon(Icons.phone),
                hintText: '9876543210',
                keyboardType: TextInputType.phone,
                maxLength: 10,
                (value) {
                  if (value == null || value.isEmpty) {
                    return 'Phone number is required';
                  }
                  if (value.length != 10) {
                    return 'Phone number must be exactly 10 digits';
                  }
                  if (!RegExp(r'^[0-9]+$').hasMatch(value)) {
                    return 'Phone number must contain only digits';
                  }
                  if (!value.startsWith(RegExp(r'[6-9]'))) {
                    return 'Phone number must start with 6, 7, 8, or 9';
                  }
                  return null;
                },
                //   Add prefix text
                prefixText: '+91 ',
              ),
              const SizedBox(height: 25),
            ],
          ),
        ),
        actions: [
          Row(
            children: [
              Expanded(
                child: AppTextButton(
                  buttonText: 'Cancel',
                  onPressed: () => Navigator.pop(context),
                  gradientColors: ColorTheme.color.cancelButtonColor,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AppTextButton(
                  buttonText: 'Create',
                  onPressed: () async {
                    // await _customerControllerApi.createCustomer(
                    //   context: context,
                    //   name: name.text,
                    //   phone: phone.text,
                    //   webUri: webUri,
                    // );

                    Navigator.pop(context);
                  },
                  gradientColors: [
                    ColorTheme.color.warehouseBackgroundColor,
                    ColorTheme.color.warehouseBackgroundColor,
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget customerDropdown() {
    return Column(
      children: [
        textFieldHighLight("Select Customer"),

        GestureDetector(
          onTap: () {
            _showCustomerSelectionDialog();
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(Icons.person, color: Colors.grey.shade700),
                const SizedBox(width: 10),

                Expanded(
                  child: Text(
                    _selectedCustomerId == null
                        ? "Select Customer"
                        : "${_customerNameController.text} (${_customerPhoneController.text})",
                    style: TextStyle(
                      fontSize: 15,
                      color: _customerNameController.text.isEmpty
                          ? Colors.grey
                          : Colors.black,
                    ),
                  ),
                ),

                /// Clear button
                if (_selectedCustomerId != null)
                  IconButton(
                    icon: const Icon(Icons.clear, size: 20),
                    onPressed: () {
                      setState(() {
                        _selectedCustomerId = null;
                        _customerAccount = null;
                        _customerNameController.clear();
                        _customerPhoneController.clear();
                      });
                    },
                  )
                else
                  const Icon(Icons.arrow_drop_down),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBody() {
    return SingleChildScrollView(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.blue.shade200),
            ),
            child: Row(
              children: [
                Icon(Icons.receipt, color: Colors.blue.shade700),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      googleInterText(
                        'Invoice: ${widget.sale.invoiceNo}',
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue.shade700,
                      ),
                      SizedBox(height: 4),
                      googleInterText(
                        'Date: ${widget.sale.invoiceDate!.day.toString().padLeft(2, '0')}-${widget.sale.invoiceDate!.month.toString().padLeft(2, '0')}-${widget.sale.invoiceDate!.year}',
                        fontSize: 12,
                        color: Colors.grey.shade700,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          sizedBoxH15(),
          textFieldHighLight('Customer Information'),
          sizedBoxH15(),
          textFieldHighLight('Customer Name'),
          textFieldHighLightView(
            _customerNameController.text.isEmpty
                ? widget.sale.customerName ?? 'N/A'
                : _customerNameController.text,
            Icons.person,
          ),
          sizedBoxH15(),
          textFieldHighLight('Phone Number'),
          textFieldHighLightView(
            _customerPhoneController.text.isEmpty
                ? widget.sale.customerPhone ?? 'N/A'
                : _customerPhoneController.text,
            Icons.phone,
          ),
          sizedBoxH15(),
          textFieldHighLight('Email Address'),
          textFieldHighLightView(
            _customerEmailController.text.isEmpty
                ? (widget.sale.customerEmail == null ||
                          widget.sale.customerEmail!.isEmpty
                      ? 'email not available'
                      : widget.sale.customerEmail!)
                : _customerEmailController.text,
            Icons.email,
          ),
          sizedBoxH15(),
          textFieldHighLight('Address'),
          textFieldHighLightView(
            _customerAddressController.text.isEmpty
                ? (widget.sale.customerAddress == null ||
                          widget.sale.customerAddress!.isEmpty
                      ? 'address not available'
                      : widget.sale.customerAddress!)
                : _customerAddressController.text,
            Icons.home,
          ),
          sizedBoxH15(),
          textFieldHighLight('GST IN'),
          textFieldHighLightView(
            _customerGSTINController.text.isEmpty
                ? (widget.sale.customerGSTIN == null ||
                          widget.sale.customerGSTIN!.isEmpty
                      ? 'gst not available'
                      : widget.sale.customerGSTIN!)
                : _customerGSTINController.text,
            Icons.confirmation_num,
          ),
          sizedBoxH15(),
          Divider(thickness: 2),
          sizedBoxH15(),

          textFieldHighLight('Sale Items'),
          sizedBoxH15(),
          ListView.builder(
            shrinkWrap: true,
            physics: NeverScrollableScrollPhysics(),
            itemCount: _selectedItems.length,
            itemBuilder: (context, index) {
              final item = _selectedItems[index];
              final product = item['product'] as ProductModelApi;
              final double itemTotal = item['quantity'] * item['sellingPrice'];

              return Card(
                margin: EdgeInsets.only(bottom: 12),
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor:
                            ColorTheme.color.warehouseBackgroundColor,
                        foregroundColor: Colors.white,
                        child: Text('${index + 1}'),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item['description'],
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Qty: ${item['quantity']} × ₹${item['sellingPrice'].toStringAsFixed(2)}',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey.shade700,
                              ),
                            ),
                            Text(
                              'GST: ${product.cgst + product.sgst}%',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '₹${itemTotal.toStringAsFixed(2)}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: Colors.green.shade700,
                            ),
                          ),
                          SizedBox(height: 4),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const Divider(thickness: 2),
          sizedBoxH15(),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              textFieldHighLight('Return Items'),
              ElevatedButton.icon(
                onPressed: _showReturnItemDialog,
                icon: Icon(Icons.add),
                label: Text('Return Item'),
                style: ButtonStyle(
                  backgroundColor: WidgetStateProperty.all(
                    ColorTheme.color.warehouseBackgroundColor,
                  ),
                  foregroundColor: WidgetStateProperty.all(Colors.white),
                  shape: WidgetStateProperty.all<RoundedRectangleBorder>(
                    RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  padding: WidgetStateProperty.all<EdgeInsets>(
                    EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                  ),
                  textStyle: WidgetStateProperty.all<TextStyle>(
                    GoogleFonts.getFont(
                      'Inter',
                      color: ColorTheme.color.blackColor,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.1,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ],
          ),
          sizedBoxH15(),
          sizedBoxH15(),
          if (_returnedItems.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  children: [
                    Icon(
                      Icons.shopping_cart_outlined,
                      size: 64,
                      color: Colors.grey.shade400,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'No Return added yet',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  ],
                ),
              ),
            )
          else
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _returnedItems.length,
              itemBuilder: (context, index) {
                final entry = _returnedItems[index];
                final item = entry.saleItem;
                final qty = entry.quantity;
                final isLocked = entry.locked;
                final double gstPercent = item.cgstRate + item.sgstRate;
                final double itemTotal =
                    qty * item.costRate * gstPercent / 100 +
                    qty * item.costRate;

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: isLocked
                              ? Colors.grey
                              : ColorTheme.color.warehouseBackgroundColor,
                          foregroundColor: Colors.white,
                          child: Text('${index + 1}'),
                        ),
                        const SizedBox(width: 12),

                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.description,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 4),

                              Text(
                                'Qty: $qty × ₹${item.costRate.toStringAsFixed(2)}',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey.shade700,
                                ),
                              ),

                              Text(
                                'GST: $gstPercent%',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                ),
                              ),

                              if (entry.returnDate != null)
                                Text(
                                  'Date: ${entry.returnDate!.day.toString().padLeft(2, '0')}-'
                                  '${entry.returnDate!.month.toString().padLeft(2, '0')}-'
                                  '${entry.returnDate!.year}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade600,
                                  ),
                                ),

                              if (isLocked)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(
                                    "Already Returned",
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.orange.shade700,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),

                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '₹${itemTotal.toStringAsFixed(2)}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: Colors.green.shade700,
                              ),
                            ),
                            const SizedBox(height: 4),

                            /// 🔒 Hide delete if already returned
                            if (!isLocked)
                              IconButton(
                                icon: const Icon(
                                  Icons.delete,
                                  color: Colors.red,
                                  size: 20,
                                ),
                                onPressed: () {
                                  setState(() {
                                    _returnedItems.removeAt(index);
                                    _calculateReturnTotals();
                                  });
                                },
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          const Divider(thickness: 2),
          sizedBoxH15(),
          Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Column(
              children: [
                _buildTotalRow('Return Subtotal', _returnSubtotal),
                _buildTotalRow('CGST', _returnCGST),
                _buildTotalRow('SGST', _returnSGST),
                Divider(thickness: 2),
                _buildTotalRow(
                  'Grand Total\nReturn Amount',
                  _returnTotal,
                  isBold: true,
                ),
                SizedBox(height: 8),
                _buildTotalRow(
                  'Total Items',
                  _returnQuantity,
                  isQuantity: true,
                ),
              ],
            ),
          ),

          sizedBoxH15(),
          const Divider(thickness: 2),
          sizedBoxH15(),
          Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                googleInterText("Payment Summary", fontSize: 16),
                const SizedBox(height: 8),
                _buildTotalRow('Invoice Total', widget.sale.grandTotal),
                _buildTotalRow(
                  'Paid',
                  widget.sale.paidAmount,
                  color: Colors.green,
                ),
                _buildTotalRow(
                  'Due After Return',
                  _newDueAfterReturn,
                  color: Colors.red,
                ),
                _buildTotalRow(
                  'Payment Method',
                  widget.sale.paymentMethod ?? "N/A",
                ),
                _buildTotalRow('Payment Status', widget.sale.paymentStatus),
                _buildTotalRow(
                  'Sale Date',
                  '${widget.sale.createdAt!.day.toString().padLeft(2, '0')}-${widget.sale.createdAt!.month.toString().padLeft(2, '0')}-${widget.sale.createdAt!.year}',
                ),
              ],
            ),
          ),
          sizedBoxH15(),
          const Divider(thickness: 2),
          sizedBoxH15(),
          buildSectionCard(
            title: 'Payment Return',
            children: [
              googleInterText(
                "After processing the return, you can choose to refund the return amount to the customer or keep it as store credit for future purchases.",
                fontSize: 14,
                color: Colors.grey.shade700,
              ),
              const SizedBox(height: 12),
              Column(
                children: [
                  AppTextButton(
                    onPressed: _returnedItems.isEmpty
                        ? null
                        : () {
                            setState(() {
                              selectedReturnMode = "refund";
                              showRefundPaymentSection = true;
                            });
                          },
                    buttonText: 'Refund to Customer',
                    gradientColors: [
                      ColorTheme.color.warehouseBackgroundColor,
                      ColorTheme.color.warehouseBackgroundColor,
                    ],
                  ),
                  const SizedBox(height: 12),
                  AppTextButton(
                    onPressed: _returnedItems.isEmpty
                        ? null
                        : () async {
                            final customers = await _customerControllerApi
                                .fetchCustomerList(
                                  context: context,
                                  webUri: webUri,
                                );

                            setState(() {
                              selectedReturnMode = "store_credit";
                              _customers = customers;
                            });
                          },
                    buttonText: 'Keep as Store Credit',
                    gradientColors: ColorTheme.color.cancelButtonColor,
                  ),
                ],
              ),

              // if (showRefundPaymentSection) ...[
              //   sizedBoxH15(),
              //   textFieldHighLight('Payment Information'),
              //   sizedBoxH15(),

              //   paymentSelection(),
              // ],
              AnimatedSwitcher(
                duration: Duration(milliseconds: 300),
                child: selectedReturnMode == "refund"
                    ? Column(
                        children: [
                          sizedBoxH15(),
                          textFieldHighLight('Payment Information'),
                          sizedBoxH15(),
                          paymentSelection(),
                          if (_customerAccount != null) ...[
                            sizedBoxH15(),
                            paymentRefundInformation(),
                          ],
                        ],
                      )
                    : selectedReturnMode == "store_credit"
                    ? Column(
                        children: [
                          sizedBoxH15(),
                          textFieldHighLight('Store Credit Information'),
                          sizedBoxH15(),
                          creditSummary(),
                          sizedBoxH15(),
                          if (_customerAccount != null)
                            storeCreditInformation(),
                        ],
                      )
                    : SizedBox(),
              ),
            ],
          ),
          sizedBoxH15(),
          const Divider(thickness: 2),
          sizedBoxH15(),
          textFieldHighLight('Reason For Return (Optional)'),
          textFormField(
            _notesController,
            prefixIcon: Icon(Icons.note),
            hintText: 'Reason (Optional)',
            minLines: 2,
            maxLines: 4,
            (value) => null,
          ),
          sizedBoxH15(),
          Row(
            children: [
              Expanded(
                child: buttonWithIcon(
                  "Cancel Return",
                  Icon(Icons.cancel_rounded),
                  gradientColors: ColorTheme.color.cancelButtonColor,
                  onPressed: () {
                    Navigator.pop(context);
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AppTextButton(
                  buttonText: isUpdatingSale ? 'Returning...' : 'Return Sale',
                  onPressed: isUpdatingSale
                      ? null
                      : () {
                          if (selectedReturnMode == null) {
                            showAppSnackBar(
                              context,
                              "Please select Refund or Store Credit before confirming",
                            );
                            return;
                          }
                          if (selectedReturnMode == "store_credit" &&
                              _selectedCustomerId == null) {
                            showAppSnackBar(
                              context,
                              "Please select a customer for store credit",
                            );
                            return;
                          }
                          _confirmReturnDialog();
                        },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isLargeScreen = constraints.maxWidth > 900;

        return Scaffold(
          backgroundColor: const Color(0xFFF3F4F6),
          appBar: AppBar(
            backgroundColor: ColorTheme.color.warehouseBackgroundColor,
            title: googleInterText(
              "Return Sale - ${widget.sale.invoiceNo}",
              color: ColorTheme.color.textWhiteColor,
              fontWeight: FontWeight.w700,
              fontSize: 20,
            ),
            iconTheme: const IconThemeData(color: Colors.white),
            elevation: 6,
            centerTitle: true,
            actions: [
              // IconButton(
              //   onPressed: () => _deleteSaleWithConfirmation(context, widget.sale),
              //   icon: Icon(Icons.delete_outline_rounded, color: Colors.white),
              //   tooltip: 'Delete Sale',
              // ),
            ],
          ),
          body: Padding(
            padding: const EdgeInsets.all(20),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Form(key: _formKey, child: _buildBody()),
              ),
            ),
          ),
        );
      },
    );
  }
}

class ReturnItemUiModel {
  final SaleItemModelApi saleItem;
  double quantity;
  final bool locked;
  final DateTime? returnDate;

  ReturnItemUiModel({
    required this.saleItem,
    required this.quantity,
    this.locked = false,
    this.returnDate,
  });
}

class CustomerModel {
  final String id;
  final String name;
  final String phone;

  CustomerModel({required this.id, required this.name, required this.phone});

  factory CustomerModel.fromJson(Map<String, dynamic> json) {
    return CustomerModel(
      id: json["_id"],
      name: json["name"],
      phone: json["phone"] ?? "",
    );
  }
}
