// screens/sales/edit_sale_screen.dart
import 'dart:convert';
import 'package:business_inventory_app/api/controllers/product_controllers_api.dart';
import 'package:business_inventory_app/api/model/product_model_api.dart';
import 'package:business_inventory_app/api/model/sales_model_api.dart';
import 'package:business_inventory_app/globals_variables.dart';
import 'package:business_inventory_app/utils/code/text_code.dart';
import 'package:business_inventory_app/utils/form/appTextButton_form.dart';
import 'package:business_inventory_app/utils/form/textForm_form.dart';
import 'package:business_inventory_app/utils/space_widget_utils.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:go_router/go_router.dart';

import '../../api/controllers/customer_controllers_api.dart';
import '../../api/controllers/sales_controller_api.dart';
import '../../api/model/login_model_api.dart';
import '../../utils/code/build_code.dart';
import '../../utils/code/sales_fun_code.dart';
import '../../utils/code/scanner/product_scanner_code.dart';
import '../../utils/fonts/google_fonts_utils.dart';
import '../../utils/form/smart_email_field.dart';
import '../../utils/theme/color/color_theme.dart';
import '../product/weight/weight_input_field.dart';
import '../session/user_session.dart';

class EditSaleScreen extends StatefulWidget {
  final LoginModelApi user;
  final SaleModelApi sale;

  const EditSaleScreen({super.key, required this.user, required this.sale});

  static String routeName(String companyName, String saleId) =>
      '/$companyName/sales/edit/$saleId';
  static String routePath(String companyName) =>
      '/$companyName/sales/edit/:saleId';

  @override
  State<EditSaleScreen> createState() => _EditSaleScreenState();
}

class _EditSaleScreenState extends State<EditSaleScreen> {
  LoginModelApi? _user;
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  // Controllers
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
  final TextEditingController _creditController = TextEditingController();
  // API Controllers
  final ProductControllersApi _productControllerApi = ProductControllersApi();
  final SalesControllersApi _salesControllerApi = SalesControllersApi();

  // State variables
  bool _webCameraAvailable = true;
  bool _isUpdatingSale = false;

  List<ProductModelApi> _availableProducts = [];
  List<Map<String, dynamic>> _selectedItems = [];
  Map<String, ProductModelApi> _productByName = {};
  Map<String, dynamic>? _customerAccount;

  String _paymentStatus = 'Unpaid';
  String _paymentMethod = 'Cash';
  String selectedUnit = 'pieces';

  // Calculated totals
  double _subtotal = 0.0;
  double _totalCGST = 0.0;
  double _totalSGST = 0.0;
  double _totalGST = 0.0;
  double _grandTotal = 0.0;
  double _totalQuantity = 0.0;
  double _originalGrandTotal = 0.0;
  double _useCredit = 0.0;

  double get _difference => (_grandTotal - _originalGrandTotal);

  double get _availableCredit =>
      (_customerAccount?['totalCredit'] ?? 0).toDouble();

  double get _remainingAfterCredit {
    final remaining = _difference - _useCredit;
    return remaining.clamp(0.0, double.infinity);
  }

  bool get _hasRemainingCredit {
    return (_availableCredit - _useCredit) > 0.01;
  }

  @override
  void initState() {
    super.initState();
    _user = widget.user;
    _loadDataAndProduct();
  }

  Future<void> _loadDataAndProduct() async {
    _user = UserSession.instance.value;
    _loadUserData();
    _loadProducts();
  }

  Future<void> _loadUserData() async {
    final pref = await SharedPreferences.getInstance();
    final userJson = pref.getString('user');
    if (userJson != null) {
      final decodedUser = jsonDecode(userJson);
      setState(() {});
    }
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

  Future<void> _loadCustomerAccount() async {
    try {
      final account = await CustomerControllersApi().getCustomerAccount(
        context: context,
        customerId: widget.sale.customerId!,
        webUri: webUri,
      );

      if (!mounted) return;

      setState(() {
        _customerAccount = account;
      });
    } catch (e) {
      debugPrint("Customer account error: $e");
    }
  }

  void _syncEditCredit() {
    final available = _availableCredit;

    double useCredit = _useCredit;

    if (useCredit > available) {
      useCredit = available;
    }

    if (useCredit > _difference) {
      useCredit = _difference;
    }

    final remaining = (_difference - useCredit).clamp(0.0, double.infinity);

    setState(() {
      _useCredit = useCredit;

      if ((available - useCredit) > 0.01) {
        // force fully paid
        _paymentStatus = 'Paid';
      }

      _paidAmountController.text = remaining.toStringAsFixed(2);

      _creditController.text = useCredit.toStringAsFixed(2);
    });
  }

  void _loadExistingSaleData() {
    _customerNameController.text = widget.sale.billedTo;
    _customerPhoneController.text =
        widget.sale.customerPhone?.replaceFirst('+91', '') ?? '';
    _customerEmailController.text = widget.sale.customerEmail ?? '';
    _customerAddressController.text = widget.sale.customerAddress ?? '';
    _customerGSTINController.text = widget.sale.customerGSTIN ?? '';
    _notesController.text = widget.sale.notes ?? '';

    _loadCustomerAccount();

    // Load payment details
    _paymentStatus = widget.sale.paymentStatus;
    _paymentMethod = widget.sale.paymentMethod ?? 'Cash';
    _paidAmountController.text = widget.sale.paidAmount.toString();
    _originalGrandTotal = widget.sale.grandTotal;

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
          companyName: _user!.companyName,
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

    _calculateTotals();
  }

  bool _isWeightUnit(String unit) {
    final unitLower = unit.toLowerCase();
    return [
      'kg',
      'g',
      'mg',
      'gram',
      'kilogram',
      'litre',
      'liter',
      'l',
      'ml',
      'millilitre',
      'milliliter',
    ].contains(unitLower);
  }

  //   Get appropriate help text based on unit
  String _getQuantityHelpText(String unit) {
    if (_isWeightUnit(unit)) {
      return 'Decimal values allowed (e.g., 2.5 $unit)';
    } else {
      return 'Whole numbers only for $unit';
    }
  }

  //   Format quantity for display
  String _formatQuantity(double qty, String unit) {
    if (_isWeightUnit(unit)) {
      // Show decimal for weight units (only if needed)
      return qty.toStringAsFixed(qty == qty.toInt() ? 0 : 2);
    } else {
      // Show whole number for pieces
      return qty.toInt().toString();
    }
  }

  void _rebuildProductNameMap() {
    _productByName = {
      for (final p in _availableProducts) normalizeCode(p.name): p,
    };
  }

  double _resolveFinalPrice(ProductModelApi product) {
    // If product price already includes GST, use the final price directly
    if (product.isPriceIncludingGst) {
      return product.priceWithGst;
    }

    // Otherwise, calculate GST on top of base price
    final gstRate = product.totalGst; // e.g. 18
    final gstAmount = product.price * (gstRate / 100);

    return product.price + gstAmount;
  }

  void _showAddItemDialog() {
    _rebuildProductNameMap();
    ProductModelApi? selectedProduct;
    double quantity = 1.0;
    double sellingPrice = 0.0;

    List<ProductModelApi> filteredProducts = _availableProducts;
    TextEditingController searchController = TextEditingController();
    TextEditingController quantityController = TextEditingController(text: '1');
    TextEditingController priceController = TextEditingController();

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
            void applyProduct(ProductModelApi product) {
              final finalPrice = _resolveFinalPrice(product);

              setDialogState(() {
                selectedProduct = product;
                sellingPrice = finalPrice;
                priceController.text = finalPrice.toStringAsFixed(2);
                quantityController.text = '1';
                searchController.text = product.name;
              });
            }

            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: googleInterText('Add Item to Sale'),
              content: SingleChildScrollView(
                child: SizedBox(
                  width: MediaQuery.of(context).size.width > 970
                      ? MediaQuery.of(context).size.width * 0.35
                      : MediaQuery.of(context).size.width * 0.95,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      //   SEARCHABLE PRODUCT SELECTOR
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 250),
                            switchInCurve: Curves.easeOut,
                            switchOutCurve: Curves.easeIn,
                            transitionBuilder: (child, animation) {
                              return FadeTransition(
                                opacity: animation,
                                child: SizeTransition(
                                  sizeFactor: animation,
                                  axisAlignment: -1,
                                  child: child,
                                ),
                              );
                            },

                            child:
                                (selectedProduct == null &&
                                    searchController.text.isEmpty)
                                ? (!kIsWeb
                                      // MOBILE
                                      ? buildMobileScanner(
                                          context,
                                          applyProduct,
                                          productByName: _productByName,
                                        )
                                      // WEB
                                      : (_webCameraAvailable
                                            ? buildWebCameraScanner(
                                                context,
                                                applyProduct, // cleaner

                                                () {
                                                  setDialogState(() {
                                                    _webCameraAvailable = false;
                                                  });
                                                },

                                                productByName: _productByName,
                                              )
                                            : buildHardwareScannerFallback(
                                                applyProduct,
                                              )))
                                : const SizedBox(key: ValueKey('empty')),
                          ),

                          const SizedBox(height: 10),
                          textFieldHighLight('Search Product'),
                          textFormField(
                            searchController,
                            (value) =>
                                value!.isEmpty ? 'Enter Product Name' : null,
                            labelText: 'Type product name, code, or type...',
                            hintText: 'Type product name, code, or type...',
                            prefixIcon: Icon(Icons.search),
                            suffixIcon: searchController.text.isNotEmpty
                                ? IconButton(
                                    icon: Icon(Icons.clear),
                                    onPressed: () {
                                      setDialogState(() {
                                        searchController.clear();
                                        filteredProducts = _availableProducts;
                                      });
                                    },
                                  )
                                : null,
                            onChanged: (value) {
                              setDialogState(() {
                                if (value.isEmpty) {
                                  filteredProducts = _availableProducts;
                                } else {
                                  filteredProducts = _availableProducts.where((
                                    product,
                                  ) {
                                    final searchLower = value.toLowerCase();
                                    final nameLower = product.name
                                        .toLowerCase();
                                    final codeLower = product.code
                                        .toLowerCase();
                                    final typeLower = product.type
                                        .toLowerCase();

                                    return nameLower.contains(searchLower) ||
                                        codeLower.contains(searchLower) ||
                                        typeLower.contains(searchLower);
                                  }).toList();
                                }
                              });
                            },
                          ),

                          SizedBox(height: 10),

                          // Selected Product Display
                          if (selectedProduct != null)
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: isLowStock(selectedProduct!)
                                    ? Colors.red.shade50
                                    : Colors.green.shade50,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: isLowStock(selectedProduct!)
                                      ? Colors.red.shade200
                                      : Colors.green.shade200,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    isLowStock(selectedProduct!)
                                        ? Icons.warning_amber_rounded
                                        : Icons.check_circle,
                                    color: isLowStock(selectedProduct!)
                                        ? Colors.red.shade700
                                        : Colors.green,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          selectedProduct!.name,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                          ),
                                        ),
                                        Text(
                                          'Stock: ${_formatQuantity(selectedProduct!.stock, selectedProduct!.unit)} ${selectedProduct!.unit} | Price: ₹${selectedProduct!.priceWithGst}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: isLowStock(selectedProduct!)
                                                ? Colors.red.shade700
                                                : Colors.grey.shade700,
                                          ),
                                        ),
                                        if (isLowStock(selectedProduct!))
                                          Padding(
                                            padding: const EdgeInsets.only(
                                              top: 2,
                                            ),
                                            child: Text(
                                              'Low Stock',
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: Colors.red.shade700,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.close, size: 20),
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                    onPressed: () {
                                      setDialogState(() {
                                        selectedProduct = null;
                                        sellingPrice = 0.0;
                                        priceController.clear();
                                      });
                                    },
                                  ),
                                ],
                              ),
                            ),

                          SizedBox(height: 10),

                          // Product List
                          if (searchController.text.isNotEmpty &&
                              selectedProduct == null)
                            Container(
                              height: 200,
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.grey.shade300),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: filteredProducts.isEmpty
                                  ? Center(
                                      child: Padding(
                                        padding: const EdgeInsets.all(16.0),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.search_off,
                                              size: 48,
                                              color: Colors.grey.shade400,
                                            ),
                                            const SizedBox(height: 8),
                                            Text(
                                              'No products found',
                                              style: TextStyle(
                                                color: Colors.grey.shade600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    )
                                  : buildProductList(
                                      context: context,
                                      filteredProducts: filteredProducts,
                                      onSelect: (product) {
                                        final finalPrice = _resolveFinalPrice(
                                          product,
                                        );

                                        setDialogState(() {
                                          selectedProduct = product;
                                          sellingPrice = finalPrice;
                                          priceController.text = finalPrice
                                              .toStringAsFixed(2);
                                          searchController.clear();
                                          filteredProducts = _availableProducts;
                                        });
                                      },
                                    ),
                            ),
                        ],
                      ),

                      const SizedBox(height: 15),

                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          textFieldHighLight('Quantity'),
                          SizedBox(height: 8),

                          if (selectedProduct != null &&
                              _isWeightUnit(selectedProduct!.unit))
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
                                  ? 'Available: ${_formatQuantity(selectedProduct!.stock, selectedProduct!.unit)} ${selectedProduct!.unit}'
                                  : 'Enter quantity',
                              suffixText: selectedProduct?.unit ?? '',
                              keyboardType:
                                  const TextInputType.numberWithOptions(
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
                                      !_isWeightUnit(selectedProduct!.unit)) {
                                    final roundedQty = quantity
                                        .round()
                                        .toDouble();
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
                                  return 'Max: ${_formatQuantity(selectedProduct!.stock, selectedProduct!.unit)} ${selectedProduct!.unit}';
                                }

                                return null;
                              },
                            ),

                          if (selectedProduct != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 8.0),
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.blue.shade50,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: Colors.blue.shade200,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      _isWeightUnit(selectedProduct!.unit)
                                          ? Icons.scale
                                          : Icons.format_list_numbered,
                                      size: 16,
                                      color: Colors.blue.shade700,
                                    ),
                                    SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _getQuantityHelpText(
                                          selectedProduct!.unit,
                                        ),
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.blue.shade700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),

                      const SizedBox(height: 15),

                      // Selling Price Input
                      textFieldHighLight('Selling Price (Per Unit)'),
                      textFormField(
                        priceController,
                        (value) =>
                            value!.isEmpty ? 'Enter Selling Price' : null,
                        hintText: selectedProduct != null
                            ? 'Default: ₹${selectedProduct!.price}'
                            : 'Enter price',
                        prefixIcon: Icon(Icons.currency_rupee),
                        keyboardType: TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (value) {
                          sellingPrice = double.tryParse(value) ?? 0.0;
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                Column(
                  children: [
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
                              if (selectedProduct == null) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Please select a product'),
                                  ),
                                );
                                return;
                              }

                              if (quantity <= 0) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Quantity must be greater than 0',
                                    ),
                                  ),
                                );
                                return;
                              }

                              if (quantity > selectedProduct!.stock) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Insufficient stock! Available: ${_formatQuantity(selectedProduct!.stock, selectedProduct!.unit)} ${selectedProduct!.unit}',
                                    ),
                                  ),
                                );
                                return;
                              }

                              if (!_isWeightUnit(selectedProduct!.unit) &&
                                  quantity != quantity.roundToDouble()) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Please use whole numbers for ${selectedProduct!.unit}',
                                    ),
                                  ),
                                );
                                return;
                              }

                              setState(() {
                                _selectedItems.add(<String, dynamic>{
                                  'productId': selectedProduct!.id,
                                  'quantity': quantity,
                                  'description': selectedProduct!.name,
                                  'sellingPrice': sellingPrice,
                                  'product': selectedProduct,
                                });
                                _calculateTotals();
                              });

                              Navigator.pop(context);
                            },
                            buttonText: 'Add Item',
                          ),
                        ),
                      ],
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

  void _calculateTotals() {
    double subtotal = 0.0;
    double totalCGST = 0.0;
    double totalSGST = 0.0;
    double totalQuantity = 0.0;

    for (var item in _selectedItems) {
      //   Add explicit casting
      final ProductModelApi product = item['product'] as ProductModelApi;
      final double quantity = (item['quantity'] as num).toDouble();
      final double price = (item['sellingPrice'] as num).toDouble();

      final double itemCost = quantity * price;
      final double cgst = (itemCost * product.cgst) / 100;
      final double sgst = (itemCost * product.sgst) / 100;

      subtotal += itemCost;
      totalCGST += cgst;
      totalSGST += sgst;
      totalQuantity += quantity;
    }

    setState(() {
      _subtotal = subtotal;
      _totalCGST = totalCGST;
      _totalSGST = totalSGST;
      _totalGST = totalCGST + totalSGST;
      _grandTotal = subtotal + _totalGST;
      _totalQuantity = totalQuantity;
    });
  }

  void _removeItem(int index) {
    setState(() {
      _selectedItems.removeAt(index);
      _calculateTotals();
    });
  }

  Widget _buildInfoRow(String label, String value, Color color) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        googleInterText(label, fontSize: 13, color: Colors.grey.shade700),

        googleInterText(
          value,
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ],
    );
  }

  Future<String?> _showPaymentMethodSheet() async {
    return await showModalBottomSheet<String>(
      context: context,

      builder: (context) {
        final methods = ["Cash", "Card", "UPI", "Bank"];

        return Container(
          padding: const EdgeInsets.all(20),

          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              googleInterText(
                "Select Payment Method",
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),

              const SizedBox(height: 20),

              ...methods.map(
                (method) => ListTile(
                  leading: const Icon(Icons.payments_outlined),

                  title: Text(method),

                  onTap: () {
                    Navigator.pop(context, method);
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _updateSale() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add at least one item'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final difference = (_grandTotal - _originalGrandTotal);

    String? adjustmentType;

    String? adjustmentPaymentMethod;

    // =========================================================
    // HANDLE INVOICE INCREASE
    // =========================================================

    if (difference > 0.01) {
      final availableCredit = (_customerAccount?['totalCredit'] ?? 0)
          .toDouble();

      final usableCredit = difference > availableCredit
          ? availableCredit
          : difference;

      final remainingAmount = (difference - usableCredit).clamp(
        0.0,
        double.infinity,
      );

      final hasUnusedCredit = (availableCredit - usableCredit) > 0.01;
      final result = await showModalBottomSheet<Map<String, String>>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (context) {
          return Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 50,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),

                const SizedBox(height: 20),

                const SizedBox(height: 20),

                // =====================================================
                // FULLY COVERED BY STORE CREDIT
                // =====================================================
                if (remainingAmount <= 0.01) ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.green.shade200),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.account_balance_wallet_rounded,
                          color: Colors.green.shade700,
                          size: 38,
                        ),

                        const SizedBox(height: 12),

                        googleInterText(
                          "Fully Covered By Store Credit",
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.green.shade700,
                        ),

                        const SizedBox(height: 8),

                        googleInterText(
                          "₹${usableCredit.toStringAsFixed(2)} will be adjusted from customer credit balance.",
                          fontSize: 13,
                          textAlign: TextAlign.center,
                          color: Colors.grey.shade700,
                        ),

                        const SizedBox(height: 18),

                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () {
                              Navigator.pop(context, {"type": "store_credit"});
                            },

                            icon: const Icon(Icons.check),

                            label: const Text("Use Store Credit"),

                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green.shade700,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ]
                // =====================================================
                // PAYMENT STILL REQUIRED
                // =====================================================
                else ...[
                  googleInterText(
                    "How would you like to handle the remaining ₹${remainingAmount.toStringAsFixed(2)} ?",
                    fontSize: 15,
                    textAlign: TextAlign.center,
                    color: Colors.grey.shade700,
                  ),

                  const SizedBox(height: 20),

                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),

                          onTap: () {
                            Navigator.pop(context, {"type": "due"});
                          },

                          child: Container(
                            padding: const EdgeInsets.all(18),

                            decoration: BoxDecoration(
                              color: Colors.orange.shade50,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.orange.shade200),
                            ),

                            child: Column(
                              children: [
                                Icon(
                                  Icons.warning_amber_rounded,
                                  color: Colors.orange.shade700,
                                  size: 32,
                                ),

                                const SizedBox(height: 10),

                                googleInterText(
                                  "Add To Due",
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),

                                const SizedBox(height: 4),

                                googleInterText(
                                  "Customer will pay later",
                                  fontSize: 11,
                                  textAlign: TextAlign.center,
                                  color: Colors.grey.shade600,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(width: 12),

                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),

                          onTap: () async {
                            final method = await _showPaymentMethodSheet();

                            if (method == null) return;

                            Navigator.pop(context, {
                              "type": "payment",
                              "method": method,
                            });
                          },

                          child: Container(
                            padding: const EdgeInsets.all(18),

                            decoration: BoxDecoration(
                              color: Colors.green.shade50,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.green.shade200),
                            ),

                            child: Column(
                              children: [
                                Icon(
                                  Icons.payments_rounded,
                                  color: Colors.green.shade700,
                                  size: 32,
                                ),

                                const SizedBox(height: 10),

                                googleInterText(
                                  "Receive Payment",
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),

                                const SizedBox(height: 4),

                                googleInterText(
                                  "Collect remaining amount",
                                  fontSize: 11,
                                  textAlign: TextAlign.center,
                                  color: Colors.grey.shade600,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 24),

                googleInterText(
                  "How would you like to handle the additional amount?",
                  fontSize: 15,
                  textAlign: TextAlign.center,
                  color: Colors.grey.shade700,
                ),

                const SizedBox(height: 20),

                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () {
                          Navigator.pop(context, {"type": "due"});
                        },
                        child: Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: Colors.orange.shade50,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.orange.shade200),
                          ),
                          child: Column(
                            children: [
                              Icon(
                                Icons.warning_amber_rounded,
                                color: Colors.orange.shade700,
                                size: 32,
                              ),

                              const SizedBox(height: 10),

                              googleInterText(
                                "Add To Due",
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),

                              const SizedBox(height: 4),

                              googleInterText(
                                "Customer will pay later",
                                fontSize: 11,
                                textAlign: TextAlign.center,
                                color: Colors.grey.shade600,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () {
                          Navigator.pop(context, {
                            "type": "payment",
                            "method": _paymentMethod,
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: Colors.green.shade50,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.green.shade200),
                          ),
                          child: Column(
                            children: [
                              Icon(
                                Icons.payments_rounded,
                                color: Colors.green.shade700,
                                size: 32,
                              ),

                              const SizedBox(height: 10),

                              googleInterText(
                                "Receive Payment",
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),

                              const SizedBox(height: 4),

                              googleInterText(
                                "Customer paid now",
                                fontSize: 11,
                                textAlign: TextAlign.center,
                                color: Colors.grey.shade600,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),
              ],
            ),
          );
        },
      );

      if (result == null) {
        return;
      }

      adjustmentType = result["type"];

      adjustmentPaymentMethod = result["method"];
    }
    // =========================================================
    // HANDLE INVOICE REDUCTION
    // =========================================================
    else if (difference < -0.01) {
      final refundAmount = difference.abs();

      final result = await showModalBottomSheet<Map<String, String>>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (context) {
          return Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 50,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),

                const SizedBox(height: 20),

                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.red.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.trending_down_rounded,
                        color: Colors.red.shade700,
                        size: 28,
                      ),

                      const SizedBox(width: 12),

                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            googleInterText(
                              "Invoice Reduced",
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),

                            const SizedBox(height: 4),

                            googleInterText(
                              "Invoice reduced by ₹${refundAmount.toStringAsFixed(2)}",
                              fontSize: 13,
                              color: Colors.grey.shade700,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                googleInterText(
                  "How would you like to handle the reduced amount?",
                  fontSize: 15,
                  textAlign: TextAlign.center,
                  color: Colors.grey.shade700,
                ),

                const SizedBox(height: 20),

                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () {
                          Navigator.pop(context, {
                            "type": "refund",
                            "method": _paymentMethod,
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.red.shade200),
                          ),
                          child: Column(
                            children: [
                              Icon(
                                Icons.undo_rounded,
                                color: Colors.red.shade700,
                                size: 32,
                              ),

                              const SizedBox(height: 10),

                              googleInterText(
                                "Refund Customer",
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),

                              const SizedBox(height: 4),

                              googleInterText(
                                "Return money now",
                                fontSize: 11,
                                textAlign: TextAlign.center,
                                color: Colors.grey.shade600,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () {
                          Navigator.pop(context, {"type": "store_credit"});
                        },
                        child: Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: Colors.deepPurple.shade50,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: Colors.deepPurple.shade200,
                            ),
                          ),
                          child: Column(
                            children: [
                              Icon(
                                Icons.account_balance_wallet_rounded,
                                color: Colors.deepPurple.shade700,
                                size: 32,
                              ),

                              const SizedBox(height: 10),

                              googleInterText(
                                "Add Store Credit",
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),

                              const SizedBox(height: 4),

                              googleInterText(
                                "Customer can use later",
                                fontSize: 11,
                                textAlign: TextAlign.center,
                                color: Colors.grey.shade600,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),
              ],
            ),
          );
        },
      );

      if (result == null) {
        return;
      }

      adjustmentType = result["type"];

      adjustmentPaymentMethod = result["method"];
    }

    // =========================================================
    // CONTINUE OLD FLOW
    // =========================================================

    setState(() {
      _isUpdatingSale = true;
    });

    try {
      final items = _selectedItems
          .map(
            (item) => {
              'productId': item['productId'],
              'quantity': item['quantity'],
              'description': item['description'],
              'sellingPrice': item['sellingPrice'],
            },
          )
          .toList();

      final name = _customerNameController.text.trim();

      final customerDetails = {
        'name': name,
        'billedTo': name,
        'phone': '+91${_customerPhoneController.text.trim()}',
        'email': _customerEmailController.text.trim(),
        'address': _customerAddressController.text.trim(),
        'gstin': _customerGSTINController.text.trim(),
      };

      double paidAmount = widget.sale.paidAmount;

      if (difference > 0 && adjustmentType == "payment") {
        paidAmount += difference;
      }

      final paymentDetails = {
        'status': difference > 0 && adjustmentType == "due"
            ? "Partial"
            : "Paid",
        'paidAmount': paidAmount,
        'method': _paymentMethod,
      };

      final updatedSale = await _salesControllerApi.updateSale(
        context: context,
        saleId: widget.sale.id!,
        items: items,
        customerDetails: customerDetails,
        paymentDetails: paymentDetails,
        notes: _notesController.text.trim(),

        // NEW
        adjustmentType: adjustmentType,

        adjustmentPaymentMethod: adjustmentPaymentMethod,

        webUri: webUri,
      );

      if (!mounted) return;

      if (updatedSale != null) {
        // NOTIFY
        SalesNotifier.notify();

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.green,
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),

                const SizedBox(width: 10),

                Expanded(
                  child: googleInterText(
                    'Sale updated successfully',
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        );

        Navigator.of(context).pop(updatedSale);
      }
    } catch (e) {
      debugPrint("Update sale error: $e");

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Update failed'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUpdatingSale = false;
        });
      }
    }
  }
  // Add this method to your screen (sale_detail_screen.dart or sales_list_screen.dart)

  Future<void> _deleteSaleWithConfirmation(
    BuildContext context,
    SaleModelApi sale,
  ) async {
    //    Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        //    Use separate context
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.red, size: 28),
            SizedBox(width: 12),
            Text('Delete Sale?'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Are you sure you want to delete this sale?',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            SizedBox(height: 16),
            Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.red.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        size: 20,
                        color: Colors.red.shade700,
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'This action cannot be undone!',
                          style: TextStyle(
                            color: Colors.red.shade700,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 8),
                  Text(
                    '• Invoice: ${sale.invoiceNo}',
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                  ),
                  Text(
                    '• Customer: ${sale.billedTo}',
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                  ),
                  Text(
                    '• Amount: ₹${sale.grandTotal.toStringAsFixed(2)}',
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                  ),
                ],
              ),
            ),
            SizedBox(height: 12),
            Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green.shade200),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.inventory_2,
                    size: 20,
                    color: Colors.green.shade700,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Stock will be restored for ${sale.items.length} item(s)',
                      style: TextStyle(
                        color: Colors.green.shade700,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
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
                  buttonText: 'Cancel',
                  onPressed: () => Navigator.pop(
                    dialogContext,
                    false,
                  ), //    Use dialogContext
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AppTextButton(
                  buttonText: 'Delete',
                  onPressed: () => Navigator.pop(
                    dialogContext,
                    true,
                  ), //    Use dialogContext
                  gradientColors: [Colors.red, Colors.red],
                ),
              ),
            ],
          ),
        ],
      ),
    );

    //    Process delete AFTER dialog is fully closed
    if (confirmed == true) {
      // Show loading with separate context
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (loadingContext) => Center(
          //    Use separate context
          child: Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Deleting sale and restoring stock...'),
                ],
              ),
            ),
          ),
        ),
      );

      try {
        //    Call delete API
        final success = await SalesControllersApi().deleteSale(
          context: context,
          saleId: sale.id!,
          webUri: webUri,
        );

        //    Close loading dialog
        if (context.mounted) Navigator.pop(context);

        if (success && context.mounted) {
          //    Show success message
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.white),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Sale deleted successfully',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          'Stock restored for ${sale.items.length} items',
                          style: TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 3),
            ),
          );

          //    Add small delay before final navigation
          await Future.delayed(Duration(milliseconds: 300));

          //    Pop the detail screen
          if (context.mounted) {
            Navigator.pop(context, true);
          }
        }
      } catch (e) {
        // Close loading dialog
        // if (context.mounted) Navigator.pop(context);

        // Show error
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to delete sale: $e'),
              backgroundColor: Colors.red,
              duration: Duration(seconds: 4),
            ),
          );
        }
      }
    }
  }

  Widget leftPart() {
    return Column(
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

        // Customer Information
        textFieldHighLight('Customer Information'),
        sizedBoxH15(), textFieldHighLight('Customer Name'),
        textFormField(
          _customerNameController,
          prefixIcon: Icon(Icons.person),
          hintText: 'Customer Name',
          (value) {
            if (value == null || value.isEmpty) {
              return 'Customer name is required';
            }
            return null;
          },
        ),
        sizedBoxH15(), textFieldHighLight('Phone Number'),
        textFormField(
          _customerPhoneController,
          prefixIcon: Icon(Icons.phone),
          hintText: '9876543210',
          keyboardType: TextInputType.phone,
          maxLength: 10,
          (value) {
            if (value == null || value.isEmpty) {
              return 'Phone number is required';
            }
            if (value.length != 10) {
              return 'Must be exactly 10 digits';
            }
            if (!value.startsWith(RegExp(r'[6-9]'))) {
              return 'Invalid phone number';
            }
            return null;
          },
          prefixText: '+91 ',
        ),
        sizedBoxH15(),
        textFieldHighLight('Customer Email (Optional)'),
        SmartEmailField(
          controller: _customerEmailController,
          hintText: 'Customer@gmail.com',
          domains: const [
            'gmail.com',
            'yahoo.com',
            'icloud.com',
            'outlook.com',
          ],
        ),
        sizedBoxH15(), textFieldHighLight('Address'),

        textFormField(
          _customerAddressController,
          prefixIcon: Icon(Icons.location_on),
          hintText: 'Address',
          minLines: 2,
          maxLines: 3,
          (value) => null,
        ),
        sizedBoxH15(), textFieldHighLight('GST IN (Optional)'),
        textFormField(
          _customerGSTINController,
          prefixIcon: Icon(Icons.credit_card),
          inputFormatters: [UpperCaseTextFormatter()],
          hintText: 'GST IN',
          maxLength: 15,
          (value) {
            final v = value?.trim().toUpperCase() ?? '';
            if (v.isEmpty) return null;
            if (v.length != 15) {
              return 'GST number must be exactly 15 characters';
            }
            return null;
          },
        ),

        sizedBoxH15(),
        Divider(thickness: 2),
        sizedBoxH15(),

        // Items Section
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            textFieldHighLight('Sale Items'),
            ElevatedButton.icon(
              onPressed: _showAddItemDialog,
              icon: Icon(Icons.add),
              label: Text('Add Item'),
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

        // Items List
        if (_selectedItems.isEmpty)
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
                    'No items added yet',
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
          )
        else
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
                          IconButton(
                            icon: Icon(
                              Icons.delete,
                              color: Colors.red,
                              size: 20,
                            ),
                            onPressed: () => _removeItem(index),
                            padding: EdgeInsets.zero,
                            constraints: BoxConstraints(),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }

  Widget rightPart(bool isLargeScreen) {
    return Column(
      children: [
        if (!isLargeScreen) sizedBoxH15(),

        // Totals Summary
        Container(
          padding: EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Column(
            children: [
              _buildTotalRow('Subtotal', _subtotal),
              _buildTotalRow('CGST', _totalCGST),
              _buildTotalRow('SGST', _totalSGST),
              Divider(thickness: 2),
              _buildTotalRow('Grand Total', _grandTotal, isBold: true),
              SizedBox(height: 8),
              _buildTotalRow('Total Items', _totalQuantity, isQuantity: true),
            ],
          ),
        ),

        sizedBoxH15(),
        Divider(thickness: 2),
        sizedBoxH15(),

        // Payment Section
        // Payment Section
        // Payment Adjustment Info
        textFieldHighLight('Payment Adjustment'),
        sizedBoxH15(),

        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.blue.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.blue.shade200),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline, color: Colors.blue.shade700, size: 22),

              const SizedBox(width: 10),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    googleInterText(
                      "Edit Sale Payment Handling",
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue.shade700,
                    ),

                    const SizedBox(height: 6),

                    googleInterText(
                      "Payment adjustments will be handled automatically during update based on invoice changes.",
                      fontSize: 13,
                      color: Colors.blue.shade700,
                    ),

                    const SizedBox(height: 10),

                    if (_difference > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.orange.shade200),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.trending_up_rounded,
                              size: 18,
                              color: Colors.orange.shade700,
                            ),

                            const SizedBox(width: 8),

                            Expanded(
                              child: googleInterText(
                                "Invoice increased by ₹${_difference.toStringAsFixed(2)}",
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.orange.shade700,
                              ),
                            ),
                          ],
                        ),
                      ),

                    if (_difference < 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.red.shade200),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.trending_down_rounded,
                              size: 18,
                              color: Colors.red.shade700,
                            ),

                            const SizedBox(width: 8),

                            Expanded(
                              child: googleInterText(
                                "Invoice reduced by ₹${_difference.abs().toStringAsFixed(2)}",
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.red.shade700,
                              ),
                            ),
                          ],
                        ),
                      ),

                    if (_difference.abs() <= 0.01)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.green.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.green.shade200),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.check_circle_outline,
                              size: 18,
                              color: Colors.green.shade700,
                            ),

                            const SizedBox(width: 8),

                            Expanded(
                              child: googleInterText(
                                "No payment adjustment required",
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.green.shade700,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),

        sizedBoxH15(),

        textFieldHighLight('Notes'),
        textFormField(
          _notesController,
          prefixIcon: Icon(Icons.note),
          hintText: 'Notes (Optional)',
          minLines: 2,
          maxLines: 4,
          (value) => null,
        ),

        const SizedBox(height: 25),

        // Action Buttons
        Row(
          children: [
            // Expanded(
            //   child: buttonWithIcon(
            //     "Cancel Bill",
            //     Icon(Icons.cancel_rounded),
            //     gradientColors: ColorTheme.color.cancelButtonColor,
            //     onPressed: () {
            //       if (context.canPop()) {
            //         context.pop();
            //       } else {
            //         context.go(
            //           '/${_user!.companyName}/sales/edit/${widget.sale.id}',
            //           extra: {'user': _user!, 'sale': widget.sale},
            //         );
            //       }
            //     },
            //   ),
            // ),
            // const SizedBox(width: 12),
            Expanded(
              child: AppTextButton(
                buttonText: _isUpdatingSale ? 'Updating...' : 'Update Sale',
                onPressed: _isUpdatingSale ? null : _updateSale,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildViewWeb(bool isLargeScreen) {
    return Row(
      children: [
        Expanded(flex: 5, child: SingleChildScrollView(child: leftPart())),
        const SizedBox(width: 24),
        Expanded(
          flex: 5,
          child: SingleChildScrollView(child: rightPart(isLargeScreen)),
        ),
      ],
    );
  }

  Widget _buildViewMobile(bool isLargeScreen) {
    return SingleChildScrollView(
      child: Column(children: [leftPart(), rightPart(isLargeScreen)]),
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
              "Edit Sale - ${widget.sale.invoiceNo}",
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
                child: Form(
                  key: _formKey,
                  child: isLargeScreen
                      ? _buildViewWeb(isLargeScreen)
                      : _buildViewMobile(isLargeScreen),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTotalRow(
    String label,
    double value, {
    bool isBold = false,
    bool isQuantity = false,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: isBold ? 18 : 14,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          Text(
            isQuantity
                ? value.toStringAsFixed(0)
                : '₹${value.toStringAsFixed(2)}',
            style: TextStyle(
              fontSize: isBold ? 18 : 14,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              color: isBold ? Colors.green.shade700 : Colors.black,
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _customerNameController.dispose();
    _customerPhoneController.dispose();
    _customerEmailController.dispose();
    _customerAddressController.dispose();
    _customerGSTINController.dispose();
    _notesController.dispose();
    _paidAmountController.dispose();
    super.dispose();
  }
}
