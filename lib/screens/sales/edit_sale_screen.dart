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
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../api/controllers/sales_controller_api.dart';
import '../../api/model/login_model_api.dart';
import '../../utils/fonts/google_fonts_utils.dart';
import '../../utils/theme/color/color_theme.dart';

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

  // API Controllers
  final ProductControllersApi _productControllerApi = ProductControllersApi();
  final SalesControllersApi _salesControllerApi = SalesControllersApi();

  // State variables
  bool _isUpdatingSale = false;
  List<ProductModelApi> _availableProducts = [];
  List<Map<String, dynamic>> _selectedItems = [];

  String _paymentStatus = 'Unpaid';
  String _paymentMethod = 'Cash';

  // Calculated totals
  double _subtotal = 0.0;
  double _totalCGST = 0.0;
  double _totalSGST = 0.0;
  double _totalGST = 0.0;
  double _grandTotal = 0.0;
  double _totalQuantity = 0.0;

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _user = widget.user;
    _loadProducts();
    if (_customerEmailController.text.isEmpty) {
      selectedDomain = 'gmail.com';
    }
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

    // Load payment details
    _paymentStatus = widget.sale.paymentStatus;
    _paymentMethod = widget.sale.paymentMethod ?? 'Cash';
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

  void _showAddItemDialog() {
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
                      //   SEARCHABLE PRODUCT SELECTOR
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Search Field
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
                              padding: EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.green.shade50,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: Colors.green.shade200,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.check_circle,
                                    color: Colors.green,
                                    size: 20,
                                  ),
                                  SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          selectedProduct!.name,
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                          ),
                                        ),
                                        Text(
                                          'Stock: ${_formatQuantity(selectedProduct!.stock, selectedProduct!.unit)} ${selectedProduct!.unit} | Price: ₹${selectedProduct!.price}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey.shade700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: Icon(Icons.close, size: 20),
                                    padding: EdgeInsets.zero,
                                    constraints: BoxConstraints(),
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

                      // Quantity Input
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          textFieldHighLight('Quantity'),
                          SizedBox(height: 8),
                          textFormField(
                            quantityController,
                            focusNode: quantityFocusNode,
                            hintText: selectedProduct != null
                                ? 'Available: ${_formatQuantity(selectedProduct!.stock, selectedProduct!.unit)} ${selectedProduct!.unit}'
                                : 'Enter quantity',
                            suffixText: selectedProduct?.unit ?? '',
                            keyboardType: TextInputType.numberWithOptions(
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
                                //   Auto-format for pieces (whole numbers only)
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

                              //   Check stock availability
                              if (selectedProduct != null &&
                                  qty > selectedProduct!.stock) {
                                return 'Max: ${_formatQuantity(selectedProduct!.stock, selectedProduct!.unit)} ${selectedProduct!.unit}';
                              }

                              //   Validate whole numbers for pieces
                              if (selectedProduct != null &&
                                  !_isWeightUnit(selectedProduct!.unit) &&
                                  qty != qty.roundToDouble()) {
                                return 'Whole numbers only';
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
                Row(
                  children: [
                    Expanded(
                      child: AppTextButton(
                        onPressed: () {
                          Navigator.pop(context);
                        },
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

  Future<void> _updateSale() async {
    if (_formKey.currentState!.validate()) {
      if (_selectedItems.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please add at least one item'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      setState(() {
        _isUpdatingSale = true;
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

        final customerDetails = {
          'name': _customerNameController.text.trim(),
          'phone': '+91${_customerPhoneController.text.trim()}',
          if (_customerEmailController.text.trim().isNotEmpty)
            'email': _customerEmailController.text.trim(),
          if (_customerAddressController.text.trim().isNotEmpty)
            'address': _customerAddressController.text.trim(),
          if (_customerGSTINController.text.trim().isNotEmpty)
            'gstin': _customerGSTINController.text.trim(),
        };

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

        //   Call update API
        final updatedSale = await _salesControllerApi.updateSale(
          context: context,
          saleId: widget.sale.id!,
          items: items,
          customerDetails: customerDetails,
          paymentDetails: paymentDetails,
          notes: _notesController.text.trim(),
          webUri: webUri,
        );

        if (updatedSale != null && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Sale updated successfully!'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context, updatedSale);
        }
      } catch (e) {
        debugPrint('Update sale error: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to update sale: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } finally {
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

  final List<String> mailDomains = [
    'gmail.com',
    'yahoo.com',
    'icloud.com',
    'outlook.com',
  ];
  String? selectedDomain = 'gmail.com';

  void _updateMail() {
    String mail = _customerEmailController.text.split('@')[0];
    _customerEmailController.text = '$mail@$selectedDomain';
    _customerEmailController.selection = TextSelection.fromPosition(
      TextPosition(offset: mail.length),
    );
  }

  void _syncDomainFromTypedEmail(String value) {
    if (value.isEmpty || !value.contains('@')) {
      // If user clears or hasn't typed domain yet, keep default gmail
      setState(() => selectedDomain = 'gmail.com');
      return;
    }

    final typedDomain = value.split('@').last.toLowerCase();

    if (mailDomains.contains(typedDomain)) {
      if (selectedDomain != typedDomain) {
        setState(() => selectedDomain = typedDomain);
      }
    } else {
      // Unknown domain → clear dropdown selection
      if (selectedDomain != null) {
        setState(() => selectedDomain = null);
      }
    }
  }

  void _applyDefaultDomainWhileTyping(String value) {
    // If user already typed '@', don't interfere
    if (value.contains('@')) {
      _syncDomainFromTypedEmail(value);
      return;
    }

    // Auto-append gmail.com visually
    final local = value.trim();
    final updated = '$local@${selectedDomain ?? "gmail.com"}';

    _customerEmailController.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: local.length),
    );
  }

  @override
  Widget build(BuildContext context) {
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
      body: SingleChildScrollView(
        child: Padding(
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Invoice Number (Read-only)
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
                    textFormField(
                      _customerEmailController,
                      prefixIcon: const Icon(Icons.email_rounded),
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      hintText: 'username@gmail.com',
                      (value) {
                        if (value == null || value.trim().isEmpty) return null;
                        if (!RegExp(
                          r"^[a-zA-Z0-9+_.-]+@[a-zA-Z0-9.-]+$",
                        ).hasMatch(value.trim())) {
                          return 'Please enter a valid mail';
                        }
                        return null;
                      },
                      onChanged: (value) {
                        _applyDefaultDomainWhileTyping(value);
                      },
                      suffixIcon: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: selectedDomain,
                          hint: const Text('@domain'),
                          onChanged: (String? newValue) {
                            setState(() {
                              if (newValue == 'clear') {
                                _customerEmailController.clear();
                                selectedDomain = 'gmail.com';
                              } else {
                                selectedDomain = newValue;
                                _applyDefaultDomainWhileTyping(
                                  _customerEmailController.text
                                      .split('@')
                                      .first,
                                );
                              }
                            });
                          },
                          items: [
                            ...mailDomains.map(
                              (d) => DropdownMenuItem<String>(
                                value: d,
                                child: Text('@$d'),
                              ),
                            ),
                            const DropdownMenuItem<String>(
                              value: 'clear',
                              child: Text(
                                'Clear',
                                style: TextStyle(color: Colors.red),
                              ),
                            ),
                          ],
                        ),
                      ),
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
                      hintText: 'GSTIN (Optional)',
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
                                WidgetStateProperty.all<RoundedRectangleBorder>(
                                  RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                            padding: WidgetStateProperty.all<EdgeInsets>(
                              EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 14,
                              ),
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
                          final double itemTotal =
                              item['quantity'] * item['sellingPrice'];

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
                                    backgroundColor: ColorTheme
                                        .color
                                        .warehouseBackgroundColor,
                                    foregroundColor: Colors.white,
                                    child: Text('${index + 1}'),
                                  ),
                                  SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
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

                    sizedBoxH15(),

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
                          _buildTotalRow(
                            'Grand Total',
                            _grandTotal,
                            isBold: true,
                          ),
                          SizedBox(height: 8),
                          _buildTotalRow(
                            'Total Items',
                            _totalQuantity,
                            isQuantity: true,
                          ),
                        ],
                      ),
                    ),

                    sizedBoxH15(),
                    Divider(thickness: 2),
                    sizedBoxH15(),

                    // Payment Section
                    textFieldHighLight('Payment Information'),
                    sizedBoxH15(),

                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            children: [
                              textFieldHighLight('Payment'),
                              DropdownButtonFormField<String>(
                                isExpanded: true, // Prevent overflow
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
                                    borderSide: BorderSide(color: Colors.grey),
                                    borderRadius: BorderRadius.circular(10.0),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderSide: BorderSide(color: Colors.grey),
                                    borderRadius: BorderRadius.circular(10.0),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderSide: BorderSide(color: Colors.grey),
                                    borderRadius: BorderRadius.circular(10.0),
                                  ),
                                  alignLabelWithHint: true,
                                ),
                                items: ['Paid', 'Unpaid', 'Partial']
                                    .map(
                                      (status) => DropdownMenuItem(
                                        value: status,
                                        child: Text(
                                          status,
                                          style: TextStyle(fontSize: 14),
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
                                      _paidAmountController.text = _grandTotal
                                          .toStringAsFixed(2);
                                    } else if (_paymentStatus == 'Unpaid') {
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
                                isExpanded: true, // Prevent overflow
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
                                    borderSide: BorderSide(color: Colors.grey),
                                    borderRadius: BorderRadius.circular(10.0),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderSide: BorderSide(color: Colors.grey),
                                    borderRadius: BorderRadius.circular(10.0),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderSide: BorderSide(color: Colors.grey),
                                    borderRadius: BorderRadius.circular(10.0),
                                  ),
                                  alignLabelWithHint: true,
                                ),
                                items: ['Cash', 'Card', 'UPI', 'Bank']
                                    .map(
                                      (method) => DropdownMenuItem(
                                        value: method,
                                        child: Text(
                                          method,
                                          style: TextStyle(fontSize: 14),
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

                    // Conditional Amount Paid Field
                    if (_paymentStatus == 'Partial') ...[
                      textFieldHighLight('Amount Paid'),
                      textFormField(
                        _paidAmountController,
                        prefixIcon: Icon(Icons.currency_rupee),
                        hintText: 'Enter partial amount',
                        keyboardType: TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter amount paid';
                          }
                          final amount = double.tryParse(value);
                          if (amount == null) {
                            return 'Invalid amount';
                          }
                          if (amount > _grandTotal) {
                            return 'Cannot exceed ₹${_grandTotal.toStringAsFixed(2)}';
                          }
                          if (amount <= 0) {
                            return 'Amount must be greater than 0';
                          }
                          return null;
                        },
                      ),
                      sizedBoxH15(),
                    ],

                    // Info boxes for Paid/Unpaid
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

                    if (_paymentStatus == 'Paid' || _paymentStatus == 'Unpaid')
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
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(context),
                            style: OutlinedButton.styleFrom(
                              padding: EdgeInsets.symmetric(vertical: 14),
                              side: BorderSide(
                                color:
                                    ColorTheme.color.warehouseBackgroundColor,
                              ),
                              foregroundColor:
                                  ColorTheme.color.warehouseBackgroundColor,
                            ),
                            child: Text('Cancel'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _isUpdatingSale ? null : _updateSale,
                            style: ElevatedButton.styleFrom(
                              backgroundColor:
                                  ColorTheme.color.warehouseBackgroundColor,
                              foregroundColor: Colors.white,
                              padding: EdgeInsets.symmetric(vertical: 14),
                            ),
                            child: Text(
                              _isUpdatingSale ? 'Updating...' : 'Update Sale',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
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
      ),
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
