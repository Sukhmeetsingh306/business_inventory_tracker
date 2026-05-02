// screens/sales/add_new_sale.dart
import 'dart:convert';
import 'package:business_inventory_app/api/controllers/product_controllers_api.dart';
import 'package:business_inventory_app/api/model/product_model_api.dart';
import 'package:business_inventory_app/globals_variables.dart';
import 'package:business_inventory_app/utils/code/build_code.dart';
import 'package:business_inventory_app/utils/code/text_code.dart';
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
import '../../utils/code/sales_fun_code.dart';
import '../../utils/code/scanner/product_scanner_code.dart';
import '../../utils/fonts/google_fonts_utils.dart';
import '../../utils/form/appTextButton_form.dart';
import '../../utils/form/smart_email_field.dart';
import '../../utils/theme/color/color_theme.dart';
import '../customer/create_customer_screen.dart';
import '../product/weight/weight_input_field.dart';
import '../session/user_session.dart';
import 'invoice/invoice_preview_screen.dart';
import 'sales_return_screen.dart';

class AddNewSale extends StatefulWidget {
  final LoginModelApi user;

  const AddNewSale({super.key, required this.user});

  static String routeName(String companyName) => '/$companyName/sales/add-sale';
  static String routePath(String companyName) => '/$companyName/sales/add-sale';

  @override
  State<AddNewSale> createState() => _AddNewSaleState();
}

class _AddNewSaleState extends State<AddNewSale> {
  LoginModelApi? _user;
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  // Controllers
  final TextEditingController _customerNameController = TextEditingController();
  final TextEditingController _customerPhoneController =
      TextEditingController();
  final TextEditingController _mailController = TextEditingController();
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
  final CustomerControllersApi _customerControllerApi =
      CustomerControllersApi();

  // State variables
  bool _isCreatingSale = false;
  bool _webCameraAvailable = true;
  bool isLoading = true;

  List<ProductModelApi> _availableProducts = [];
  List<Map<String, dynamic>> _selectedItems = [];
  List<Map<String, dynamic>> customers = [];
  List<Map<String, dynamic>> filteredCustomers = [];

  Map<String, ProductModelApi> _productByName = {};
  Map<String, dynamic>? _customerAccount;
  Map<String, dynamic>? _selectedCustomer;

  String? errorMessage;
  String _paymentStatus = 'Paid';
  String _paymentMethod = 'Cash';
  String selectedUnit = 'pieces';
  String? _selectedCustomerId;

  // Calculated totals
  double _subtotal = 0.0;
  double _totalCGST = 0.0;
  double _totalSGST = 0.0;
  double _totalGST = 0.0;
  double _grandTotal = 0.0;
  double _totalQuantity = 0.0;
  double _useCredit = 0.0;
  double quantity = 1.0;

  @override
  void initState() {
    super.initState();
    _loadUserAndProduct();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final extra = GoRouterState.of(context).extra as Map?;

      final customer = extra?['customer'];

      if (customer != null) {
        _applySelectedCustomer(customer);
      }
    });
    _user = widget.user;
    _paidAmountController.text = _grandTotal.toStringAsFixed(2);

    _productByName = {
      for (final p in _availableProducts) normalizeCode(p.name): p,
    };
  }

  Future<void> _loadUserAndProduct() async {
    _user = UserSession.instance.value;
    _loadProducts();
    _loadUserData();
  }

  void _applySelectedCustomer(Map<String, dynamic> customer) async {
    setState(() {
      _selectedCustomer = customer;
      _selectedCustomerId = customer['_id'];

      _customerNameController.text = customer['name'] ?? '';
      _customerPhoneController.text = customer['phone'] ?? '';
      _mailController.text = customer['email'] ?? '';
      _customerGSTINController.text = customer['gstNumber'] ?? '';

      final comp = customer["addressComponents"];
      final fullAddress = comp != null
          ? "${comp["street"] ?? ""}, ${comp["city"] ?? ""}, ${comp["state"] ?? ""}, ${comp["postalCode"] ?? ""}"
          : "";

      _customerAddressController.text = customer["address"] ?? fullAddress;
    });

    // 🔥 Fetch account (credit + due)
    final account = await _customerControllerApi.getCustomerAccount(
      context: context,
      customerId: customer['_id'],
      webUri: webUri,
    );

    if (!mounted) return;

    setState(() {
      _customerAccount = account;
    });
  }

  Future<void> _loadUserData() async {
    final pref = await SharedPreferences.getInstance();
    final userJson = pref.getString('user');
    if (userJson != null) {
      final decodedUser = jsonDecode(userJson);
      setState(() {
        _user = LoginModelApi.fromLogin(decodedUser);
      });
    }
  }

  Future<void> _loadProducts() async {
    try {
      final products = await _productControllerApi.fetchProducts(context);

      setState(() {
        _availableProducts = products;
      });

      // debugPrint('Loaded ${products.length} products');
      // debugPrint('Barcode map size: ${_productByCode.length}');
    } catch (e) {
      debugPrint('Error loading products: $e');
    }
  }

  Future<void> _checkCustomerAccount() async {
    if (_selectedCustomerId == null || _customerNameController.text.isEmpty)
      return;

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

  Future<void> _loadCustomers() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final data = await _customerControllerApi.fetchCustomerList(
        context: context,
        webUri: webUri,
      );

      setState(() {
        customers = data;
        filteredCustomers = data;
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        errorMessage = "Failed to load customers. Please try again.";
        isLoading = false;
      });
    }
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

  String? extractProductName(String raw) {
    final cleaned = normalizeCode(raw);

    // Supports: EM|wei, EM#wei, WEI#test inc, etc.
    if (cleaned.contains('|')) {
      return cleaned.split('|').last.trim();
    }
    if (cleaned.contains('#')) {
      return cleaned.split('#').last.trim();
    }

    return null; // old style barcode without name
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
                      // Search Product Section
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
                                                (product) {
                                                  applyProduct(product);
                                                },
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

  void _resetCustomerCredit() {
    setState(() {
      _customerAccount = null;
      _useCredit = 0.0;
      _creditController.clear();

      // Reset payment safely
      _paymentStatus = 'Paid';
      _paidAmountController.text = _grandTotal.toStringAsFixed(2);
    });
  }

  void _calculateTotals() {
    double subtotal = 0.0;
    double totalCGST = 0.0;
    double totalSGST = 0.0;
    double totalQuantity = 0.0;

    for (var item in _selectedItems) {
      final ProductModelApi product = item['product'];
      final double quantity = item['quantity'];
      final double price = item['sellingPrice'];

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
    _syncCreditWithTotal();
  }

  Future<void> _createSale() async {
    if (_selectedCustomerId == null) {
      if (_customerNameController.text.trim().isEmpty ||
          _customerPhoneController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Please enter customer name and phone for walk-in customer',
            ),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
    }
    if (_formKey.currentState!.validate()) {
      if (_selectedItems.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please add at least one item to the sale'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      setState(() {
        _isCreatingSale = true;
      });

      try {
        final items = _selectedItems.map((item) {
          return {
            'productId': item['productId'],
            'quantity': item['quantity'],
            'description': item['description'],
            'sellingPrice': item['sellingPrice'],
          };
        }).toList();

        final name =
            _selectedCustomerId == null || _customerNameController.text.isEmpty
            ? "Walk-in Customer"
            : _customerNameController.text.trim();

        final Map<String, String> customerDetails = {
          'name': name,
          'phone': '+91${_customerPhoneController.text.trim()}',
          'address': _customerAddressController.text.trim(),
          'gstin': _customerGSTINController.text.trim(),
        };

        final email = _mailController.text.trim();
        if (email.isNotEmpty) {
          customerDetails['email'] = email;
        }

        final Map<String, dynamic> businessDetails = {
          'name': _user!.companyName,
          'address': _user!.address ?? '',
          'gstin': _user!.gstNumber ?? '',
          'panNumber': _user!.panNumber,
          'companyNumber': _user!.companyNumber,
        };

        final Map<String, String>? bankDetails =
            (_user?.bankName != null && _user?.bankAccountNumber != null)
            ? {
                'bankName': _user!.bankName,
                'bankBranch': _user?.bankBranch ?? '',
                'accountNumber': _user!.bankAccountNumber,
                'ifscCode': _user?.ifsCode ?? '',
              }
            : null;

        double paidAmount = 0.0;
        if (_paymentStatus == 'Paid') {
          paidAmount = _grandTotal - _useCredit;
        } else if (_paymentStatus == 'Unpaid') {
          paidAmount = 0.0;
        } else if (_paymentStatus == 'Partial') {
          paidAmount = double.tryParse(_paidAmountController.text) ?? 0.0;
        }

        final paymentDetails = {
          'status': _paymentStatus,
          'paidAmount': paidAmount,
          'method': _paymentMethod,
        };

        final sale = await _salesControllerApi.createSale(
          context: context,
          billedTo: name,
          items: items,
          customerDetails: customerDetails,
          customerId: _selectedCustomerId,
          businessDetails: businessDetails,
          bankDetails: bankDetails,
          paymentDetails: paymentDetails,
          reverseCharge: 'N',
          authorizedSignatory: 'Authorized Signatory',
          notes: _notesController.text.trim(),
          useCreditAmount: _useCredit,
          webUri: webUri,
        );

        if (sale != null && mounted) {
          SalesNotifier.notify();

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Sale created! Invoice: ${sale.invoiceNo}'),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 2),
            ),
          );

          if (kIsWeb) {
            context.go(
              InvoicePreviewScreen.routeName(_user!.companyName),
              extra: {'user': _user!, 'sale': sale},
            );
          } else {
            context.push(
              InvoicePreviewScreen.routeName(_user!.companyName),
              extra: {'user': _user!, 'sale': sale},
            );
          }
        }
      } catch (e) {
        debugPrint('Create sale error: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to create sale: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } finally {
        setState(() {
          _isCreatingSale = false;
        });
      }
    }
  }

  void _clearForm() {
    setState(() {
      _customerNameController.clear();
      _customerPhoneController.clear();
      _mailController.clear();
      _customerAddressController.clear();
      _customerGSTINController.clear();
      _notesController.clear();
      _paidAmountController.clear();
      _selectedItems.clear();
      _paymentStatus = 'Unpaid';
      _paymentMethod = 'Cash';
      _calculateTotals();
    });
  }

  void _syncCreditWithTotal() {
    final totalCredit = (_customerAccount?['totalCredit'] ?? 0).toDouble();

    double newCredit = _useCredit;

    if (newCredit > totalCredit) newCredit = totalCredit;
    if (newCredit > _grandTotal) newCredit = _grandTotal;

    final remainingCredit = (totalCredit - newCredit).clamp(0.0, totalCredit);

    final afterCredit = (_grandTotal - newCredit).clamp(0.0, _grandTotal);

    setState(() {
      _useCredit = newCredit;

      if (remainingCredit > 0) {
        _paymentStatus = 'Paid';
        _paidAmountController.text = afterCredit.toStringAsFixed(2);
      } else {
        // Credit fully used → allow other modes
        if (_paymentStatus == 'Paid') {
          _paidAmountController.text = afterCredit.toStringAsFixed(2);
        }
      }

      _creditController.text = newCredit.toStringAsFixed(2);
    });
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
    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isLargeScreen = constraints.maxWidth > 900;
        return Scaffold(
          backgroundColor: const Color(0xFFF3F4F6),
          appBar: AppBar(
            backgroundColor: ColorTheme.color.warehouseBackgroundColor,
            title: googleInterText(
              "Create Sale",
              color: ColorTheme.color.textWhiteColor,
              fontWeight: FontWeight.w700,
              fontSize: 24,
            ),
            iconTheme: const IconThemeData(color: Colors.white),
            elevation: 6,
            centerTitle: true,
          ),
          body: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: LinearGradient(
                    colors: [
                      ColorTheme.color.warehouseBackgroundColor.withAlpha(700),
                      ColorTheme.color.warehouseBackgroundColor.withAlpha(200),
                      ColorTheme.color.warehouseBackgroundColor,
                      Color(0xFF2575FC),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 10,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 20),
                    Center(
                      child: googleInterText(
                        _user!.companyName,
                        fontSize: 24,
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8.0),
                        child: googleInterText(
                          'Create New Sale Invoice',
                          fontSize: 14,
                          color: Colors.white70,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Card(
                        color: const Color.fromARGB(231, 255, 255, 255),
                        elevation: 5,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Form(
                            key: _formKey,
                            child: isLargeScreen ? _buildWeb() : _buildMobile(),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _showCustomerSelectionDialog() async {
    final customers = await _customerControllerApi.fetchCustomerList(
      context: context,
      webUri: webUri,
    );

    if (!mounted) return;
    showCustomerDialog(
      customers,
      context,
      (customerBasic) async {
        final fullCustomer = await _customerControllerApi.getCustomerById(
          context: context,
          customerId: customerBasic["_id"],
          webUri: webUri,
        );

        setState(() {
          _selectedCustomerId = fullCustomer!["_id"];

          _customerNameController.text = fullCustomer["name"] ?? "";
          _customerPhoneController.text = fullCustomer["phone"] ?? "";
          _mailController.text = fullCustomer["email"] ?? "";

          final comp = fullCustomer["addressComponents"];
          final fullAddress = comp != null
              ? "${comp["street"] ?? ""}, ${comp["city"] ?? ""}, ${comp["state"] ?? ""}, ${comp["postalCode"] ?? ""}"
              : "";

          _customerAddressController.text =
              fullCustomer["address"] ?? fullAddress;

          _customerGSTINController.text = fullCustomer["gstNumber"] ?? "";
        });
        await _checkCustomerAccount();
      },
      () async {
        Navigator.pop(context);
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
    );
  }

  Widget _buildLeft() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sizedBoxH15(),
        customerDropdown(
          _showCustomerSelectionDialog,
          _customerNameController,
          _customerPhoneController,
          () {
            setState(() {
              _selectedCustomerId = null;
              _customerAccount = null;
              _customerNameController.clear();
              _customerPhoneController.clear();
              _mailController.clear();
              _customerAddressController.clear();
              _customerGSTINController.clear();
            });
            _resetCustomerCredit();
          },
          selectedCustomerId: _selectedCustomerId,
        ),
        sizedBoxH15(),
        textFieldHighLight('Customer Name'),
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
          enabled:
              _selectedCustomerId == null ||
              _customerNameController.text.isEmpty,
        ),
        sizedBoxH15(),
        textFieldHighLight('Phone Number'),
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
          enabled:
              _selectedCustomerId == null ||
              _customerPhoneController.text.isEmpty,
          prefixText: '+91 ',
        ),

        sizedBoxH15(),
        textFieldHighLight('Customer Email (Optional)'),
        SmartEmailField(
          controller: _mailController,
          hintText: 'Customer@gmail.com',
          domains: const [
            'gmail.com',
            'yahoo.com',
            'icloud.com',
            'outlook.com',
          ],
          selectedCustomerId:
              _selectedCustomerId == null || _mailController.text.isEmpty,
        ),
        sizedBoxH15(),
        textFieldHighLight('Address'),
        textFormField(
          _customerAddressController,
          prefixIcon: Icon(Icons.location_on),
          hintText: 'Address',
          minLines: 2,
          maxLines: 3,
          (value) => null,
          enabled:
              _selectedCustomerId == null ||
              _customerAddressController.text.isEmpty,
        ),
        sizedBoxH15(),
        textFieldHighLight('GST IN (Optional)'),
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
          enabled:
              _selectedCustomerId == null ||
              _customerGSTINController.text.isEmpty,
        ),
        sizedBoxH15(),

        Divider(thickness: 2),
        sizedBoxH15(),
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
        if (_selectedItems.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: googleInterText(
                'No items added yet',
                color: Colors.grey,
                fontSize: 16,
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
              final quantity = item['quantity'] as double;
              final price = item['sellingPrice'] as double;
              final total = quantity * price;

              return Card(
                margin: EdgeInsets.only(bottom: 10),
                child: ListTile(
                  title: Text(
                    product.name,
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    'Qty: $quantity ${product.unit} × ₹$price = ₹${total.toStringAsFixed(2)}',
                  ),
                  trailing: IconButton(
                    icon: Icon(Icons.delete, color: Colors.red),
                    onPressed: () => _removeItem(index),
                  ),
                ),
              );
            },
          ),

        sizedBoxH15(),
        Divider(thickness: 2),
      ],
    );
  }

  Widget _buildPremiumRow(
    String label,
    double value, {
    bool isHighlight = false,
    bool isGreen = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: isHighlight ? 15 : 13,
              fontWeight: isHighlight ? FontWeight.w600 : FontWeight.w500,
              color: Colors.black87,
            ),
          ),
          Text(
            '₹${value.toStringAsFixed(2)}',
            style: TextStyle(
              fontSize: isHighlight ? 16 : 14,
              fontWeight: FontWeight.bold,
              color: isHighlight
                  ? (isGreen ? Colors.green.shade700 : Colors.blue.shade700)
                  : Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRight() {
    final totalCredit = (_customerAccount?['totalCredit'] ?? 0).toDouble();
    final totalDue = (_customerAccount?['totalDue'] ?? 0).toDouble();
    final usedCredit = _useCredit;
    final remainingCredit = (totalCredit - usedCredit).clamp(0.0, totalCredit);
    final afterCredit = (_grandTotal - usedCredit).clamp(0.0, _grandTotal);
    final previousDue = (_customerAccount?['totalDue'] ?? 0).toDouble();

    final paid = double.tryParse(_paidAmountController.text) ?? 0.0;

    final newDue = (_paymentStatus == 'Unpaid')
        ? afterCredit
        : (_paymentStatus == 'Partial'
              ? (afterCredit - paid).clamp(0.0, afterCredit)
              : 0.0);

    final totalDueAfter = previousDue + newDue;

    final message = totalCredit > 0
        ? _useCredit > 0
              ? '₹${_useCredit.toStringAsFixed(2)} credit applied. Remaining payable ₹${afterCredit.toStringAsFixed(2)}'
              : 'Credit available (₹${totalCredit.toStringAsFixed(2)}). Use credit to reduce payment'
        : 'Full payment of ₹${_grandTotal.toStringAsFixed(2)} will be recorded';

    final List<String> paymentOptions = remainingCredit > 0
        ? ['Paid']
        : ['Paid', 'Partial', 'Unpaid'];

    return Column(
      children: [
        sizedBoxH15(),
        if (_customerAccount != null) ...[
          sizedBoxH15(),

          textFieldHighLight('Customer Balance'),

          Container(
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: totalDue > 0
                  ? const Color.fromARGB(255, 249, 170, 170).withAlpha(50)
                  : Colors.blue.shade50,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: totalDue > 0
                    ? const Color.fromARGB(161, 247, 25, 25)
                    : Colors.blue.shade200,
              ),
            ),
            child: Column(
              children: [
                if (totalCredit > 0 || (totalCredit == 0 && totalDue == 0))
                  _buildTotalRow('Available Credit:', totalCredit),

                if (totalDue > 0 || (totalCredit == 0 && totalDue == 0))
                  _buildTotalRow(
                    'Previous Due:',
                    totalDue,
                    color: Colors.black87,
                  ),
              ],
            ),
          ),
          if (totalCredit > 0) sizedBoxH15(),

          if (_customerAccount!['totalCredit'] > 0)
            textFieldHighLight('Use Credit'),
          if (_customerAccount!['totalCredit'] > 0)
            Focus(
              onFocusChange: (hasFocus) {
                if (hasFocus) {
                  final text = _creditController.text.trim();
                  if (text == '0' || text == '0.0' || text == '0.00') {
                    _creditController
                        .clear(); // clean input when user starts typing
                  }
                } else {
                  // 🔥 On blur → normalize + clamp value
                  double input = double.tryParse(_creditController.text) ?? 0.0;

                  final available = (_customerAccount?['totalCredit'] ?? 0)
                      .toDouble();

                  if (input > available) input = available;
                  if (input > _grandTotal) input = _grandTotal;

                  _creditController.text = input.toStringAsFixed(2);

                  setState(() {
                    _useCredit = input;

                    final totalCredit = (_customerAccount?['totalCredit'] ?? 0)
                        .toDouble();

                    final remainingCredit = (totalCredit - _useCredit).clamp(
                      0.0,
                      totalCredit,
                    );

                    if (remainingCredit > 0) {
                      _paymentStatus = 'Paid';

                      final afterCredit = (_grandTotal - _useCredit).clamp(
                        0.0,
                        _grandTotal,
                      );

                      _paidAmountController.text = afterCredit.toStringAsFixed(
                        2,
                      );
                    }
                  });
                }
              },
              child: textFormField(
                _creditController,
                prefixIcon: const Icon(Icons.account_balance_wallet),
                hintText: 'Enter credit to use',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),

                onChanged: (value) {
                  double entered = double.tryParse(value) ?? 0.0;

                  final available = (_customerAccount?['totalCredit'] ?? 0)
                      .toDouble();

                  if (entered > available) {
                    entered = available;

                    _creditController.text = entered.toStringAsFixed(2);
                    _creditController.selection = TextSelection.fromPosition(
                      TextPosition(offset: _creditController.text.length),
                    );
                  }

                  if (entered > _grandTotal) {
                    entered = _grandTotal;

                    _creditController.text = entered.toStringAsFixed(2);
                    _creditController.selection = TextSelection.fromPosition(
                      TextPosition(offset: _creditController.text.length),
                    );
                  }

                  setState(() {
                    _useCredit = entered;

                    final totalCredit = (_customerAccount?['totalCredit'] ?? 0)
                        .toDouble();

                    final remainingCredit = (totalCredit - _useCredit).clamp(
                      0.0,
                      totalCredit,
                    );

                    if (remainingCredit > 0) {
                      _paymentStatus = 'Paid';

                      final afterCredit = (_grandTotal - _useCredit).clamp(
                        0.0,
                        _grandTotal,
                      );

                      _paidAmountController.text = afterCredit.toStringAsFixed(
                        2,
                      );
                    }
                  });
                },

                (value) {
                  if (value == null || value.isEmpty) {
                    return null; // optional field
                  }

                  final amount = double.tryParse(value);
                  if (amount == null) {
                    return 'Invalid amount';
                  }

                  final available = (_customerAccount?['totalCredit'] ?? 0)
                      .toDouble();

                  if (amount > available) {
                    return 'Cannot exceed credit (₹${available.toStringAsFixed(2)})';
                  }

                  if (amount > _grandTotal) {
                    return 'Cannot exceed total (₹${_grandTotal.toStringAsFixed(2)})';
                  }

                  if (amount < 0) {
                    return 'Amount cannot be negative';
                  }

                  return null;
                },
              ),
            ),
          if (totalCredit > 0) sizedBoxH15(),
          if (_customerAccount!['totalCredit'] > 0)
            Builder(
              builder: (_) {
                final totalCredit = (_customerAccount?['totalCredit'] ?? 0)
                    .toDouble();

                final usedCredit = _useCredit;
                final remainingCredit = (totalCredit - usedCredit).clamp(
                  0.0,
                  totalCredit,
                );
                // final payable = (_grandTotal - usedCredit).clamp(
                //   0.0,
                //   _grandTotal,
                // );

                final isFullyCovered = afterCredit == 0;
                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isFullyCovered
                          ? [Colors.green.shade50, Colors.green.shade100]
                          : [Colors.blue.shade50, Colors.blue.shade100],
                    ),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isFullyCovered
                          ? Colors.green.shade300
                          : Colors.blue.shade300,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 6,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header
                      Row(
                        children: [
                          Icon(
                            Icons.account_balance_wallet,
                            color: isFullyCovered
                                ? Colors.green.shade700
                                : Colors.blue.shade700,
                            size: 22,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            "Credit Summary",
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: isFullyCovered
                                  ? Colors.green.shade800
                                  : Colors.blue.shade800,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 10),

                      // Values
                      _buildPremiumRow("Credit Used", usedCredit),
                      _buildPremiumRow("Remaining Credit", remainingCredit),

                      // const Divider(height: 18),

                      // _buildPremiumRow(
                      //   "Payable Amount",
                      //   payable,
                      //   isHighlight: true,
                      //   isGreen: isFullyCovered,
                      // ),
                    ],
                  ),
                );
              },
            ),
        ],
        sizedBoxH15(),

        // Totals Display
        Container(
          padding: EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Column(
            children: [
              _buildTotalRow('Subtotal:', _subtotal),
              _buildTotalRow('CGST:', _totalCGST),
              _buildTotalRow('SGST:', _totalSGST),
              Divider(),
              _buildTotalRow('Grand Total:', _grandTotal, isGrandTotal: true),
              _buildTotalRow('Total Items:', _totalQuantity, isQuantity: true),
              if (_customerAccount != null) ...[
                _buildTotalRow(
                  'Used Credit:',
                  _useCredit,
                  color: Colors.blue.shade800,
                ),
                _buildTotalRow('After Credit:', _grandTotal - _useCredit),
              ],
            ],
          ),
        ),

        sizedBoxH15(),
        Divider(thickness: 2),
        sizedBoxH15(),

        // Payment Section - FIXED
        textFieldHighLight('Payment Information'),
        sizedBoxH15(),
        Row(
          children: [
            Expanded(
              child: buildDropdownField(
                name: 'Payment',
                hintText: 'Payment',
                value: _paymentStatus,
                items: paymentOptions,
                onChanged: (value) {
                  setState(() {
                    final remainingCredit = (totalCredit - _useCredit).clamp(
                      0.0,
                      totalCredit,
                    );

                    // ❌ BLOCK invalid selection (CASE 3)
                    if (remainingCredit > 0 && value != 'Paid') {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Please use full credit before selecting Partial/Unpaid',
                          ),
                        ),
                      );

                      // 🔥 FORCE BACK TO PAID
                      _paymentStatus = 'Paid';
                      return;
                    }

                    _paymentStatus = value!;

                    final afterCredit = (_grandTotal - _useCredit).clamp(
                      0.0,
                      _grandTotal,
                    );

                    if (_paymentStatus == 'Paid') {
                      _paidAmountController.text = afterCredit.toStringAsFixed(
                        2,
                      );
                    } else if (_paymentStatus == 'Unpaid') {
                      _paidAmountController.text = '0';
                    } else if (_paymentStatus == 'Partial') {
                      _paidAmountController.clear();
                    }
                  });
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: buildDropdownField(
                name: 'Method',
                hintText: 'Method',
                value: _paymentMethod,
                items: const ['Cash', 'Card', 'UPI', 'Bank'],
                onChanged: (value) {
                  setState(() {
                    _paymentMethod = value!;
                  });
                },
              ),
            ),
          ],
        ),
        sizedBoxH15(),
        // Conditionally show Amount Paid field
        if (_paymentStatus == 'Partial' && remainingCredit <= 0.01) ...[
          textFieldHighLight('Amount Paid'),
          Focus(
            onFocusChange: (hasFocus) {
              if (hasFocus) {
                final text = _paidAmountController.text.trim();
                if (text == '0' || text == '0.0' || text == '0.00') {
                  _paidAmountController.clear(); // show hint instead
                }
              }
            },
            child: textFormField(
              _paidAmountController,
              prefixIcon: const Icon(Icons.currency_rupee),
              hintText: 'Enter partial amount',
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (value) {
                final entered = double.tryParse(value) ?? 0.0;

                if (entered > afterCredit) {
                  _paidAmountController.text = afterCredit.toStringAsFixed(2);
                  _paidAmountController.selection = TextSelection.fromPosition(
                    TextPosition(offset: _paidAmountController.text.length),
                  );
                }

                setState(() {});
              },
              (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter amount paid';
                }
                final amount = double.tryParse(value);
                if (amount == null) {
                  return 'Invalid amount';
                }
                // if (amount > _grandTotal) {
                //   return 'Cannot exceed grand total (₹${_grandTotal.toStringAsFixed(2)})';
                // }
                if (amount <= 0) {
                  return 'Amount must be greater than 0';
                }
                if (amount > afterCredit) {
                  return 'Cannot exceed payable (₹${afterCredit.toStringAsFixed(2)})';
                }
                return null;
              },
            ),
          ),
          sizedBoxH15(),

          // Balance info (same style as Unpaid)
          Builder(
            builder: (_) {
              final paid = double.tryParse(_paidAmountController.text) ?? 0.0;
              final afterCredit = _grandTotal - _useCredit;
              final balance = (afterCredit - paid).clamp(0.0, afterCredit);
              return Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange.shade200),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: Colors.orange.shade700,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Balance due: ₹${balance.toStringAsFixed(2)}',
                        style: TextStyle(
                          color: Colors.orange.shade700,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],

        // Show info text for Paid/Unpaid status
        if (_paymentStatus == 'Paid')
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
                  Icons.check_circle,
                  color: Colors.green.shade700,
                  size: 20,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    message,
                    style: TextStyle(
                      color: Colors.green.shade700,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),

        if (_paymentStatus == 'Unpaid' && remainingCredit <= 0.01)
          Container(
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.orange.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.orange.shade200),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline,
                  color: Colors.orange.shade700,
                  size: 20,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'No payment recorded. Full amount (₹${afterCredit.toStringAsFixed(2)}) will be due',
                    style: TextStyle(
                      color: Colors.orange.shade700,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),

        sizedBoxH15(),
        if (totalDueAfter > 0) ...[
          Builder(
            builder: (_) {
              final previousDue = (_customerAccount?['totalDue'] ?? 0)
                  .toDouble();

              final newDue = (_paymentStatus == 'Unpaid')
                  ? afterCredit
                  : (_paymentStatus == 'Partial'
                        ? (afterCredit -
                                  (double.tryParse(
                                        _paidAmountController.text,
                                      ) ??
                                      0.0))
                              .clamp(0.0, afterCredit)
                        : 0.0);

              final totalDue = previousDue + newDue;

              final hasDue = totalDue > 0;

              return Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: hasDue
                        ? [Colors.red.shade50, Colors.red.shade100]
                        : [Colors.green.shade50, Colors.green.shade100],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: hasDue ? Colors.red.shade300 : Colors.green.shade300,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 6,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    Row(
                      children: [
                        Icon(
                          Icons.receipt_long,
                          color: hasDue
                              ? Colors.red.shade700
                              : Colors.green.shade700,
                          size: 22,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          "Due Summary",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: hasDue
                                ? Colors.red.shade800
                                : Colors.green.shade800,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 10),

                    // Values
                    _buildPremiumRow("Previous Due", previousDue),

                    _buildPremiumRow("New Due", newDue),

                    const Divider(height: 18),

                    _buildPremiumRow(
                      "Total Due",
                      totalDue,
                      isHighlight: true,
                      isGreen: !hasDue,
                    ),
                  ],
                ),
              );
            },
          ),
          sizedBoxH15(),
        ],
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
            Expanded(
              child: AppTextButton(
                buttonText: 'Clear',
                onPressed: _clearForm,
                gradientColors: ColorTheme.color.cancelButtonColor,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: AppTextButton(
                buttonText: _isCreatingSale ? 'Creating...' : 'Create Sale',
                onPressed: _isCreatingSale ? null : _createSale,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildWeb() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 5, child: _buildLeft()),
        const SizedBox(width: 20),
        Expanded(flex: 5, child: _buildRight()),
      ],
    );
  }

  Column _buildMobile() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLeft(),
        // Customer Information Section
        _buildRight(),

        // Items Section

        // Display selected items
      ],
    );
  }

  Widget _buildTotalRow(
    String label,
    double value, {
    bool isGrandTotal = false,
    bool isQuantity = false,
    Color? color,
  }) {
    final finalColor =
        color ?? (isGrandTotal ? Colors.green.shade700 : Colors.black);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: isGrandTotal ? 18 : 16,
              fontWeight: isGrandTotal ? FontWeight.bold : FontWeight.normal,
              color: finalColor,
            ),
          ),
          Text(
            isQuantity
                ? value.toStringAsFixed(2)
                : '₹${value.toStringAsFixed(2)}',
            style: TextStyle(
              fontSize: isGrandTotal ? 18 : 16,
              fontWeight: isGrandTotal ? FontWeight.bold : FontWeight.normal,
              color: finalColor,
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
    _mailController.dispose();
    _customerAddressController.dispose();
    _customerGSTINController.dispose();
    _notesController.dispose();
    _paidAmountController.dispose();
    super.dispose();
  }
}
