// screens/sales/add_new_sale.dart
import 'dart:convert';
import 'package:business_inventory_app/api/controllers/product_controllers_api.dart';
import 'package:business_inventory_app/api/model/product_model_api.dart';
import 'package:business_inventory_app/globals_variables.dart';
import 'package:business_inventory_app/utils/code/text_code.dart';
import 'package:business_inventory_app/utils/form/textForm_form.dart';
import 'package:business_inventory_app/utils/space_widget_utils.dart';
import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../api/controllers/sales_controller_api.dart';
import '../../api/model/login_model_api.dart';
import '../../utils/code/sales_fun_code.dart';
import '../../utils/fonts/google_fonts_utils.dart';
import '../../utils/form/appTextButton_form.dart';
import '../../utils/theme/color/color_theme.dart';
import '../product/weight_input_field.dart';
import 'invoice_preview_screen.dart';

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

  // API Controllers
  final ProductControllersApi _productControllerApi = ProductControllersApi();
  final SalesControllersApi _salesControllerApi = SalesControllersApi();

  // State variables
  bool _isCreatingSale = false;

  List<ProductModelApi> _availableProducts = [];
  List<Map<String, dynamic>> _selectedItems = [];
  Map<String, ProductModelApi> _productByCode = {};
  Map<String, ProductModelApi> _productByName = {};

  String _paymentStatus = 'Paid';
  String _paymentMethod = 'Cash';

  // Calculated totals
  double _subtotal = 0.0;
  double _totalCGST = 0.0;
  double _totalSGST = 0.0;
  double _totalGST = 0.0;
  double _grandTotal = 0.0;
  double _totalQuantity = 0.0;

  double quantity = 1.0;
  String selectedUnit = 'pieces';

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _user = widget.user;
    _loadProducts();
    _paidAmountController.text = _grandTotal.toStringAsFixed(2);

    _productByName = {
      for (final p in _availableProducts) normalizeCode(p.name): p,
    };
  }

  final List<String> mailDomains = [
    'gmail.com',
    'yahoo.com',
    'icloud.com',
    'outlook.com',
  ];
  String selectedDomain = 'gmail.com';

  void _updateMail() {
    String mail = _mailController.text.split('@')[0];
    _mailController.text = '$mail@$selectedDomain';
    _mailController.selection = TextSelection.fromPosition(
      TextPosition(offset: mail.length),
    );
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

        _productByCode = {for (final p in products) normalizeCode(p.code): p};
      });

      debugPrint('Loaded ${products.length} products');
      debugPrint('Barcode map size: ${_productByCode.length}');
    } catch (e) {
      debugPrint('Error loading products: $e');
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

  String normalizeCode(String input) {
    return input.replaceAll('\n', '').replaceAll('\r', '').trim().toUpperCase();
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

  bool _isLowStock(ProductModelApi p) {
    if (_isWeightUnit(p.unit)) {
      return p.stock < 2.0; // weight-based
    } else {
      return p.stock < 10; // pieces-based
    }
  }

  void _rebuildProductNameMap() {
    _productByName = {
      for (final p in _availableProducts) normalizeCode(p.name): p,
    };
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
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: googleInterText('Add Item to Sale'),
              content: SingleChildScrollView(
                child: SizedBox(
                  width: MediaQuery.of(context).size.width * 0.85,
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
                                (!kIsWeb &&
                                    selectedProduct == null &&
                                    searchController.text.isEmpty)
                                ? Padding(
                                    key: const ValueKey('scanner'),
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: SizedBox(
                                      height: 220,
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(12),
                                        child: Stack(
                                          children: [
                                            MobileScanner(
                                              onDetect: (capture) {
                                                final barcode = capture
                                                    .barcodes
                                                    .firstOrNull;
                                                final raw = barcode?.rawValue;

                                                if (raw == null || raw.isEmpty)
                                                  return;

                                                final name = extractProductName(
                                                  raw,
                                                );

                                                if (name == null) {
                                                  ScaffoldMessenger.of(
                                                    context,
                                                  ).showSnackBar(
                                                    SnackBar(
                                                      content: Text(
                                                        'Invalid barcode format: $raw',
                                                      ),
                                                      behavior: SnackBarBehavior
                                                          .floating,
                                                    ),
                                                  );
                                                  return;
                                                }

                                                final product =
                                                    _productByName[name];

                                                if (product == null) {
                                                  ScaffoldMessenger.of(
                                                    context,
                                                  ).showSnackBar(
                                                    SnackBar(
                                                      content: Text(
                                                        'No product found for: $name',
                                                      ),
                                                      behavior: SnackBarBehavior
                                                          .floating,
                                                    ),
                                                  );
                                                  return;
                                                }

                                                setDialogState(() {
                                                  selectedProduct = product;
                                                  sellingPrice = product.price;
                                                  priceController.text = product
                                                      .price
                                                      .toString();
                                                  quantityController.text = '1';
                                                  searchController.text =
                                                      product.name;
                                                });
                                              },
                                            ),

                                            Align(
                                              alignment: Alignment.bottomCenter,
                                              child: Container(
                                                height: 36,
                                                color: Colors.black.withOpacity(
                                                  0.5,
                                                ),
                                                alignment: Alignment.center,
                                                child: const Text(
                                                  'Align barcode inside frame',
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 12,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  )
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
                                color: _isLowStock(selectedProduct!)
                                    ? Colors.red.shade50
                                    : Colors.green.shade50,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: _isLowStock(selectedProduct!)
                                      ? Colors.red.shade200
                                      : Colors.green.shade200,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    _isLowStock(selectedProduct!)
                                        ? Icons.warning_amber_rounded
                                        : Icons.check_circle,
                                    color: _isLowStock(selectedProduct!)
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
                                          'Stock: ${_formatQuantity(selectedProduct!.stock, selectedProduct!.unit)} ${selectedProduct!.unit} | Price: ₹${selectedProduct!.price}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: _isLowStock(selectedProduct!)
                                                ? Colors.red.shade700
                                                : Colors.grey.shade700,
                                          ),
                                        ),
                                        if (_isLowStock(selectedProduct!))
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
                                            SizedBox(height: 8),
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
                                  : ListView.builder(
                                      shrinkWrap: true,
                                      itemCount: filteredProducts.length,
                                      itemBuilder: (context, index) {
                                        final product = filteredProducts[index];
                                        final isOutOfStock = product.stock <= 0;

                                        return ListTile(
                                          dense: true,
                                          enabled: !isOutOfStock,
                                          leading: Icon(
                                            Icons.inventory_2,
                                            color: isOutOfStock
                                                ? Colors.red
                                                : Colors.green,
                                            size: 20,
                                          ),
                                          title: Text(
                                            product.name,
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                              color: isOutOfStock
                                                  ? Colors.grey
                                                  : Colors.black,
                                            ),
                                          ),
                                          subtitle: Text(
                                            'Stock: ${_formatQuantity(product.stock, product.unit)} ${product.unit} | ₹${product.price}',
                                            style: TextStyle(fontSize: 12),
                                          ),
                                          trailing: isOutOfStock
                                              ? Container(
                                                  padding: EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 4,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: Colors.red.shade50,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          4,
                                                        ),
                                                    border: Border.all(
                                                      color: Colors.red,
                                                    ),
                                                  ),
                                                  child: Text(
                                                    'Out of Stock',
                                                    style: TextStyle(
                                                      fontSize: 10,
                                                      color: Colors.red,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  ),
                                                )
                                              : null,
                                          onTap: isOutOfStock
                                              ? null
                                              : () {
                                                  setDialogState(() {
                                                    selectedProduct = product;
                                                    sellingPrice =
                                                        product.price;
                                                    priceController.text =
                                                        product.price
                                                            .toString();
                                                    searchController.clear();
                                                    filteredProducts =
                                                        _availableProducts;
                                                  });
                                                },
                                        );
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
                    if (kIsWeb)
                      AppTextButton(
                        buttonText: 'Scan BarCode',
                        onPressed: () {
                          // Optional: focus a hidden TextField for hardware scanners
                        },
                      ),
                    sizedBoxH8(),
                    Row(
                      children: [
                        Expanded(
                          child: AppTextButton(
                            onPressed: () => Navigator.pop(context),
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
  }

  Future<void> _createSale() async {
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
        // Prepare items for API
        final items = _selectedItems.map((item) {
          return {
            'productId': item['productId'],
            'quantity': item['quantity'],
            'description': item['description'],
            'sellingPrice': item['sellingPrice'],
          };
        }).toList();

        final Map<String, String> customerDetails = {
          'name': _customerNameController.text.trim(),
          'phone': '+91${_customerPhoneController.text.trim()}',
          'address': _customerAddressController.text.trim(),
          'gstin': _customerGSTINController.text.trim(),
        };

        // Add email only if user entered it
        final email = _mailController.text.trim();
        if (email.isNotEmpty) {
          customerDetails['email'] = email;
        }

        // Business details
        final Map<String, dynamic> businessDetails = {
          'name': _user!.companyName,
          'address': _user!.address ?? '',
          'gstin': _user!.gstNumber ?? '',
          'panNumber': _user!.panNumber,
          'companyNumber': _user!.companyNumber,
          //  'placeOfSupply': _user!.getPlaceOfSupply,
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

        // Payment details
        double paidAmount = 0.0;
        if (_paymentStatus == 'Paid') {
          paidAmount = _grandTotal;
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

        // debugPrint('📤 Bank Details being sent:');
        // debugPrint('bankName: ${bankDetails?['bankName']}');
        // debugPrint(
        //   'bankBranch: ${bankDetails?['bankBranch']}',
        // ); // Should show value
        // debugPrint('accountNumber: ${bankDetails?['accountNumber']}');
        // debugPrint('ifscCode: ${bankDetails?['ifscCode']}');

        final sale = await _salesControllerApi.createSale(
          context: context,
          billedTo: _customerNameController.text.trim(),
          items: items,
          customerDetails: customerDetails,
          businessDetails: businessDetails,
          bankDetails: bankDetails,
          paymentDetails: paymentDetails,
          reverseCharge: 'N',
          authorizedSignatory: 'Authorized Signatory',
          notes: _notesController.text.trim(),
          webUri: webUri,
        );

        if (sale != null && mounted) {
          // 🔔 Notify dashboard & other listeners
          SalesNotifier.notifyChange();

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Sale created! Invoice: ${sale.invoiceNo}'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );

          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  InvoicePreviewScreen(user: _user!, sale: sale),
            ),
          ).then((_) {
            _clearForm();
          });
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

  @override
  Widget build(BuildContext context) {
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
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Customer Information Section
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
                              //   Add prefix text
                              prefixText: '+91 ',
                            ),

                            sizedBoxH15(),
                            textFieldHighLight('Customer Email (Optional)'),
                            textFormField(
                              _mailController,
                              prefixIcon: const Icon(Icons.email_rounded),
                              autovalidateMode:
                                  AutovalidateMode.onUserInteraction,
                              hintText: 'customerMail@$selectedDomain',
                              (value) {
                                // OPTIONAL FIELD
                                if (value == null || value.trim().isEmpty) {
                                  return null; // allow empty
                                }

                                if (!RegExp(
                                  r"^[a-zA-Z0-9+_.-]+@[a-zA-Z0-9.-]+$",
                                ).hasMatch(value.trim())) {
                                  return 'Please enter a valid email';
                                }

                                return null;
                              },
                              suffixIcon: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: selectedDomain,
                                  alignment: Alignment.centerRight,
                                  onChanged: (String? newValue) {
                                    if (newValue != null) {
                                      setState(() {
                                        selectedDomain = newValue;
                                        _updateMail();
                                      });
                                    }
                                  },
                                  items: mailDomains.map((domain) {
                                    return DropdownMenuItem<String>(
                                      value: domain,
                                      child: Text(
                                        "@$domain",
                                        style: const TextStyle(fontSize: 14),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                              keyboardType: TextInputType.emailAddress,
                              autofillHints: const [AutofillHints.email],
                              onTap: _updateMail,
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
                            ),
                            sizedBoxH15(),
                            textFieldHighLight('GST IN (Optional)'),
                            textFormField(
                              _customerGSTINController,
                              prefixIcon: Icon(Icons.credit_card),
                              hintText: 'GST IN',
                              (value) => null,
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
                                    foregroundColor: WidgetStateProperty.all(
                                      Colors.white,
                                    ),
                                    shape:
                                        WidgetStateProperty.all<
                                          RoundedRectangleBorder
                                        >(
                                          RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              16,
                                            ),
                                          ),
                                        ),
                                    padding:
                                        WidgetStateProperty.all<EdgeInsets>(
                                          EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 14,
                                          ),
                                        ),
                                    textStyle:
                                        WidgetStateProperty.all<TextStyle>(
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

                            // Display selected items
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
                                  final product =
                                      item['product'] as ProductModelApi;
                                  final quantity = item['quantity'] as double;
                                  final price = item['sellingPrice'] as double;
                                  final total = quantity * price;

                                  return Card(
                                    margin: EdgeInsets.only(bottom: 10),
                                    child: ListTile(
                                      title: Text(
                                        product.name,
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      subtitle: Text(
                                        'Qty: $quantity ${product.unit} × ₹$price = ₹${total.toStringAsFixed(2)}',
                                      ),
                                      trailing: IconButton(
                                        icon: Icon(
                                          Icons.delete,
                                          color: Colors.red,
                                        ),
                                        onPressed: () => _removeItem(index),
                                      ),
                                    ),
                                  );
                                },
                              ),

                            sizedBoxH15(),
                            Divider(thickness: 2),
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
                                  _buildTotalRow(
                                    'Grand Total:',
                                    _grandTotal,
                                    isGrandTotal: true,
                                  ),
                                  _buildTotalRow(
                                    'Total Items:',
                                    _totalQuantity,
                                    isQuantity: true,
                                  ),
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
                                  child: Column(
                                    children: [
                                      textFieldHighLight('Payment'),
                                      DropdownButtonFormField<String>(
                                        isExpanded: true,
                                        initialValue: _paymentStatus,
                                        decoration: InputDecoration(
                                          hintText: 'Payment',
                                          hintStyle: GoogleFonts.getFont(
                                            'Inter',
                                            color: Colors.grey,
                                            fontWeight: FontWeight.w400,
                                            fontSize: 16,
                                          ),
                                          floatingLabelBehavior:
                                              FloatingLabelBehavior.never,
                                          border: OutlineInputBorder(
                                            borderSide: BorderSide(
                                              color: Colors.grey,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              10.0,
                                            ),
                                          ),
                                          enabledBorder: OutlineInputBorder(
                                            borderSide: BorderSide(
                                              color: Colors.grey,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              10.0,
                                            ),
                                          ),
                                          focusedBorder: OutlineInputBorder(
                                            borderSide: BorderSide(
                                              color: Colors.grey,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              10.0,
                                            ),
                                          ),
                                          alignLabelWithHint: true,
                                        ),
                                        items: ['Paid', 'Unpaid', 'Partial']
                                            .map(
                                              (status) => DropdownMenuItem(
                                                value: status,
                                                child: Text(
                                                  status,
                                                  style: TextStyle(
                                                    fontSize: 14,
                                                  ),
                                                ),
                                              ),
                                            )
                                            .toList(),
                                        onChanged: (value) {
                                          setState(() {
                                            _paymentStatus = value!;
                                            // Auto-fill paid amount based on status
                                            if (_paymentStatus == 'Paid') {
                                              // Set paid amount to grand total
                                              _paidAmountController.text =
                                                  _grandTotal.toStringAsFixed(
                                                    2,
                                                  );
                                            } else if (_paymentStatus ==
                                                'Unpaid') {
                                              // Set paid amount to 0
                                              _paidAmountController.text = '0';
                                            }
                                          });
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    children: [
                                      textFieldHighLight('Method'),
                                      DropdownButtonFormField<String>(
                                        isExpanded: true,
                                        initialValue: _paymentMethod,
                                        decoration: InputDecoration(
                                          hintText: 'Method',
                                          hintStyle: GoogleFonts.getFont(
                                            'Inter',
                                            color: Colors.grey,
                                            fontWeight: FontWeight.w400,
                                            fontSize: 16,
                                          ),
                                          floatingLabelBehavior:
                                              FloatingLabelBehavior.never,
                                          border: OutlineInputBorder(
                                            borderSide: BorderSide(
                                              color: Colors.grey,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              10.0,
                                            ),
                                          ),
                                          enabledBorder: OutlineInputBorder(
                                            borderSide: BorderSide(
                                              color: Colors.grey,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              10.0,
                                            ),
                                          ),
                                          focusedBorder: OutlineInputBorder(
                                            borderSide: BorderSide(
                                              color: Colors.grey,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              10.0,
                                            ),
                                          ),
                                          alignLabelWithHint: true,
                                        ),
                                        items: ['Cash', 'Card', 'UPI', 'Bank']
                                            .map(
                                              (method) => DropdownMenuItem(
                                                value: method,
                                                child: Text(
                                                  method,
                                                  style: TextStyle(
                                                    fontSize: 14,
                                                  ),
                                                ),
                                              ),
                                            )
                                            .toList(),
                                        onChanged: (value) {
                                          setState(() {
                                            _paymentMethod = value!;
                                          });
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            sizedBoxH15(),
                            // Conditionally show Amount Paid field
                            if (_paymentStatus == 'Partial') ...[
                              textFieldHighLight('Amount Paid'),
                              Focus(
                                onFocusChange: (hasFocus) {
                                  if (hasFocus) {
                                    final text = _paidAmountController.text
                                        .trim();
                                    if (text == '0' ||
                                        text == '0.0' ||
                                        text == '0.00') {
                                      _paidAmountController
                                          .clear(); // show hint instead
                                    }
                                  }
                                },
                                child: textFormField(
                                  _paidAmountController,
                                  prefixIcon: const Icon(Icons.currency_rupee),
                                  hintText: 'Enter partial amount',
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  onChanged: (value) {
                                    final entered =
                                        double.tryParse(value) ?? 0.0;

                                    if (entered > _grandTotal) {
                                      _paidAmountController.text = _grandTotal
                                          .toStringAsFixed(2);
                                      _paidAmountController.selection =
                                          TextSelection.fromPosition(
                                            TextPosition(
                                              offset: _paidAmountController
                                                  .text
                                                  .length,
                                            ),
                                          );
                                    }

                                    setState(() {}); // refresh balance view
                                  },
                                  (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Please enter amount paid';
                                    }
                                    final amount = double.tryParse(value);
                                    if (amount == null) {
                                      return 'Invalid amount';
                                    }
                                    if (amount > _grandTotal) {
                                      return 'Cannot exceed grand total (₹${_grandTotal.toStringAsFixed(2)})';
                                    }
                                    if (amount <= 0) {
                                      return 'Amount must be greater than 0';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              sizedBoxH15(),

                              // Balance info (same style as Unpaid)
                              Builder(
                                builder: (_) {
                                  final paid =
                                      double.tryParse(
                                        _paidAmountController.text,
                                      ) ??
                                      0.0;
                                  final balance = (_grandTotal - paid).clamp(
                                    0.0,
                                    _grandTotal,
                                  );

                                  return Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: Colors.orange.shade50,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: Colors.orange.shade200,
                                      ),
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
                                  border: Border.all(
                                    color: Colors.green.shade200,
                                  ),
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
                                        'Full payment of ₹${_grandTotal.toStringAsFixed(2)} will be recorded',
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

                            if (_paymentStatus == 'Unpaid')
                              Container(
                                padding: EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.orange.shade50,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: Colors.orange.shade200,
                                  ),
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
                                        'No payment recorded. Full amount (₹${_grandTotal.toStringAsFixed(2)}) will be due',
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
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: AppTextButton(
                                    buttonText: _isCreatingSale
                                        ? 'Creating...'
                                        : 'Create Sale',
                                    onPressed: _isCreatingSale
                                        ? null
                                        : _createSale,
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
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTotalRow(
    String label,
    double value, {
    bool isGrandTotal = false,
    bool isQuantity = false,
  }) {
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
            ),
          ),
          Text(
            isQuantity
                ? value.toStringAsFixed(2)
                : '₹${value.toStringAsFixed(2)}',
            style: TextStyle(
              fontSize: isGrandTotal ? 18 : 16,
              fontWeight: isGrandTotal ? FontWeight.bold : FontWeight.normal,
              color: isGrandTotal ? Colors.green.shade700 : Colors.black,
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
