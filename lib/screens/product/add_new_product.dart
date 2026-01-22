import 'dart:convert';

import 'package:business_inventory_app/api/controllers/product_controllers_api.dart';
import 'package:business_inventory_app/globals_variables.dart';
import 'package:business_inventory_app/utils/code/text_code.dart';
import 'package:business_inventory_app/utils/form/drop_down_button_form.dart';
import 'package:business_inventory_app/utils/form/textForm_form.dart';
import 'package:business_inventory_app/utils/space_widget_utils.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../api/controllers/code_controllers_api.dart';
import '../../api/model/login_model_api.dart';
import '../../utils/fonts/google_fonts_utils.dart';
import '../../utils/form/appTextButton_form.dart';
import '../../utils/theme/color/color_theme.dart';
import 'gst_fields.dart';
import 'stock_input_product.dart';

class AddNewProduct extends StatefulWidget {
  final LoginModelApi user;

  const AddNewProduct({super.key, required this.user});

  static String routeName(String companyName) =>
      '/$companyName/product/add-product';
  // static String routeName(String companyName) => '/add-product';
  static String routePath(String companyName) =>
      '/$companyName/product/add-product';

  @override
  State<AddNewProduct> createState() => _AddNewProductState();
}

class _AddNewProductState extends State<AddNewProduct> {
  LoginModelApi? _user;
  final List<Map<String, dynamic>> _savedProducts = [];

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  Key _gstFieldsKey = UniqueKey();
  Key _stockInputKey = UniqueKey();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _stockController = TextEditingController();
  final TextEditingController newCodeController = TextEditingController();
  final userCodesController = UserCodesController(webUri: webUri);
  final ProductControllersApi _productControllerApi = ProductControllersApi();
  final TextEditingController _purchaseCostController = TextEditingController();

  int descriptionCharCount = 0;

  // String currentUnit = 'kg';
  String? _selectedType;
  String? _selectedCode;
  String? _shelfCode;
  String? _selectedCompany;
  String currentUnit = 'pieces';

  bool _isAdding = false;
  bool _priceIncludesGst = false;
  bool _canShowMessage = true;

  List<String> productTypes = [];
  List<String> productCodes = [];
  List<String> shelfCode = [];
  List<String> companyNames = [];

  double currentStock = 0;
  double cgst = 0.0;
  double sgst = 0.0;
  double totalGST = 0.0;
  double finalPrice = 0.0;
  double _basePriceComputed = 0.0;

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _user = widget.user;
    currentStock = 0.0;
    currentUnit = 'pieces';
    _loadCodes();
  }

  Future<void> _loadCodes() async {
    final userCodesController = UserCodesController(webUri: webUri);
    try {
      final codes = await userCodesController.fetchCodes(context);
      setState(() {
        productTypes = codes['productTypes'] ?? [];
        productCodes = codes['productCodes'] ?? [];
        shelfCode = codes['shelfCodes'] ?? [];
        companyNames = codes['companyNames'] ?? [];
      });
    } catch (e) {
      // handle error, show snackbar etc.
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

  void _updateGST(double cgstValue, double sgstValue, double totalGstValue) {
    setState(() {
      cgst = cgstValue;
      sgst = sgstValue;
      totalGST = totalGstValue;
      _calculatePriceWithGST();
    });
  }

  void _calculatePriceWithGST() {
    final entered = double.tryParse(_priceController.text) ?? 0.0;

    setState(() {
      if (_priceIncludesGst) {
        // User entered FINAL price → derive BASE price
        if (totalGST > 0) {
          final base = entered / (1 + totalGST / 100);
          finalPrice = entered;
          _priceController.value = _priceController.value; // keep as-is
          _basePriceComputed = base;
        } else {
          finalPrice = entered;
          _basePriceComputed = entered;
        }
      } else {
        // User entered BASE price → derive FINAL price
        finalPrice = entered + (entered * totalGST / 100);
        _basePriceComputed = entered;
      }
    });
  }

  Future<void> _showCreateNewDialog(
    String category,
    List<String> targetList,
  ) async {
    final TextEditingController controller = TextEditingController();

    try {
      final newValue = await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (context) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: googleInterText('New $category'),
            content: TextField(
              controller: controller,
              decoration: InputDecoration(
                labelText: 'New $category name',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10.0),
                ),
              ),
            ),
            actions: [
              Column(
                children: [
                  AppTextButton(
                    buttonText: 'Cancel',
                    onPressed: () {
                      Navigator.pop(context, null);
                    },
                  ),
                  const SizedBox(height: 5),
                  AppTextButton(
                    buttonText: 'Add',
                    onPressed: () async {
                      final typedValue = controller.text.toUpperCase();
                      if (typedValue.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Please enter a value')),
                        );
                        return;
                      }
                      bool success = await userCodesController.addNewCode(
                        context: context,
                        category: category == 'Product Type'
                            ? 'productTypes'
                            : category == 'Product Code'
                            ? 'productCodes'
                            : category == 'Shelf Code'
                            ? 'shelfCodes'
                            : category == 'Company Name'
                            ? 'companyNames'
                            : '',
                        value: typedValue,
                      );
                      //debugPrint(
                      //   'Add code result for $category (${success ? "Success" : "Fail"})',
                      // );
                      if (context.mounted) {
                        Navigator.pop(context, success ? typedValue : null);
                      }
                    },
                  ),
                ],
              ),
            ],
          );
        },
      );

      if (newValue != null && newValue.isNotEmpty) {
        if (mounted) {
          setState(() {
            if (!targetList.contains(newValue)) {
              targetList.add(newValue);
            }
            switch (category) {
              case 'Shelf Code':
                _shelfCode = newValue;
                break;
              case 'Product Type':
                _selectedType = newValue;
                break;
              case 'Product Code':
                _selectedCode = newValue;
                break;
              case 'Company Name':
                _selectedCompany = newValue;
                break;
            }
          });
        }
      }
    } finally {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        controller.dispose();
      });
    }
  }

  void _showOnceFor2Seconds(SnackBar snackBar) {
    if (!_canShowMessage) return;

    _canShowMessage = false;

    ScaffoldMessenger.of(context).showSnackBar(snackBar);

    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        _canShowMessage = true;
      }
    });
  }

  void _saveProduct() async {
    if (_formKey.currentState!.validate()) {
      try {
        await _productControllerApi.addProduct(
          context: context,
          productName: _nameController.text.trim(),
          productDescription: _descriptionController.text.trim(),
          productType: _selectedType ?? "",
          productCode: _selectedCode ?? "",
          productPrice: double.tryParse(_priceController.text) ?? 0,
          purchaseCost: double.tryParse(_purchaseCostController.text) ?? 0,
          cgst: cgst,
          sgst: sgst,
          totalGst: totalGST,
          priceWithGst: finalPrice,
          isPriceIncludingGst: _priceIncludesGst,
          productSelfCode: _shelfCode ?? "",
          productStock: currentStock,
          unit: currentUnit,
          companyName: _selectedCompany ?? "",
          webUri: webUri,
        );

        setState(() {
          _clearForm();
        });

        // 🟢 Success
        _showOnceFor2Seconds(
          const SnackBar(
            content: Text('Product added successfully!'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
      } catch (error) {
        final msg = error.toString().toLowerCase();

        // 🟡 Duplicate product
        if (msg.contains('already') || msg.contains('exists')) {
          _showOnceFor2Seconds(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              backgroundColor: Colors.orange.shade50,
              elevation: 0,
              content: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    color: Colors.orange.shade200,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'A product with the name "${_nameController.text.trim()}" already exists.',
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
          );
        } else {
          // 🔴 Other errors
          _showOnceFor2Seconds(
            const SnackBar(
              content: Text('Failed to save product. Please try again.'),
              backgroundColor: Colors.red,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    }
  }

  void _clearForm() {
    setState(() {
      // Clear text controllers
      _nameController.clear();
      _descriptionController.clear();
      _priceController.clear();
      _stockController.text = '0';
      _purchaseCostController.text = '0';

      // Reset ALL dropdown selections
      _selectedType = null;
      _selectedCode = null;
      _shelfCode = null;
      _selectedCompany = null;

      // Reset stock and unit to defaults
      currentStock = 0.0;
      currentUnit = 'pieces';

      // Reset GST values
      cgst = 0.0;
      sgst = 0.0;
      totalGST = 0.0;
      finalPrice = 0.0;

      // Force GstFields to rebuild with fresh state
      _gstFieldsKey = UniqueKey();

      // Force StockInputWidget to rebuild (resets to pieces)
      _stockInputKey = UniqueKey();
    });

    //debugPrint('Form cleared - reset to pieces, stock = 0');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: AppBar(
        backgroundColor: ColorTheme.color.warehouseBackgroundColor,
        title: googleInterText(
          "Add Product",
          color: ColorTheme.color.textWhiteColor,
          fontWeight: FontWeight.w700,
          fontSize: 24,
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 6,
        centerTitle: true,
        actions: [],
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
                      'Add Product in Company',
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
                          children: [
                            SizedBox(height: 5),
                            textFieldHighLight('Product Name'),
                            textFormField(
                              _nameController,
                              prefixIcon: Icon(Icons.label),
                              hintText: 'Eg: Tap',
                              autovalidateMode:
                                  AutovalidateMode.onUserInteraction,
                              (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Please enter your Product name';
                                }
                                return null;
                              },
                            ),
                            sizedBoxH15(),
                            textFieldHighLight('Product Description'),
                            textFormField(
                              _descriptionController,
                              prefixIcon: Icon(Icons.description_rounded),
                              hintText: 'Product Description',
                              (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Description is required';
                                } else if (value.length < 5) {
                                  return 'Minimum 5 characters required';
                                } else if (value.length > 100) {
                                  return 'Maximum 200 characters allowed';
                                }
                                return null;
                              },
                              minLines: 2,
                              maxLines: 5,
                              maxLength: 100,
                              keyboardType: TextInputType.multiline,
                              onChanged: (value) {
                                setState(() {
                                  descriptionCharCount = value.length;
                                });
                              },
                            ),
                            Row(
                              children: [
                                Expanded(
                                  child: DropDownButtonForm(
                                    selectedCode: _selectedCompany,
                                    productCodes: companyNames,
                                    name: 'Company Name',
                                    hintText: 'Select Company Name',
                                    validator: (value) {
                                      if (value == null ||
                                          value.isEmpty ||
                                          value == 'create_new') {
                                        return 'Please select a Company Name';
                                      }
                                      return null;
                                    },
                                    onPressed: (value) async {
                                      if (value == 'create_new') {
                                        final previousValue = _selectedCompany;
                                        await _showCreateNewDialog(
                                          'Company Name',
                                          companyNames,
                                        );
                                        setState(
                                          () =>
                                              _selectedCompany = previousValue,
                                        );
                                      } else {
                                        setState(
                                          () => _selectedCompany = value,
                                        );
                                      }
                                    },
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: DropDownButtonForm(
                                    selectedCode: _selectedType,
                                    productCodes: productTypes,
                                    name: 'Product Category',
                                    hintText: 'Select Category Type',
                                    validator: (value) {
                                      if (value == null ||
                                          value.isEmpty ||
                                          value == 'create_new') {
                                        return 'Please select a Product Category';
                                      }
                                      return null;
                                    },
                                    onPressed: (value) async {
                                      if (value == 'create_new') {
                                        final previousValue = _selectedType;
                                        await _showCreateNewDialog(
                                          'Product Type',
                                          productTypes,
                                        );
                                        setState(
                                          () => _selectedType = previousValue,
                                        );
                                      } else {
                                        setState(() => _selectedType = value);
                                      }
                                    },
                                  ),
                                ),
                              ],
                            ),

                            sizedBoxH15(),

                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    children: [
                                      DropDownButtonForm(
                                        selectedCode: _selectedCode,
                                        productCodes: productCodes,
                                        name: 'HSN Code',
                                        hintText: 'Select HSN Code',
                                        validator: (value) {
                                          // Return error string if not selected (or left empty)
                                          if (value == null ||
                                              value.isEmpty ||
                                              value == 'create_new') {
                                            return 'Please select an HSN Code';
                                          }
                                          return null;
                                        },
                                        onPressed: (value) async {
                                          if (value == 'create_new') {
                                            final previousValue = _selectedCode;
                                            await _showCreateNewDialog(
                                              'Product Code',
                                              productCodes,
                                            );
                                            setState(() {
                                              _selectedCode = previousValue;
                                            });
                                          } else {
                                            setState(() {
                                              _selectedCode = value;
                                            });
                                          }
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: DropDownButtonForm(
                                    selectedCode: _shelfCode,
                                    productCodes: shelfCode,
                                    name: "Shelf Codes",
                                    //name:isLargeScreenWeb ? "Shelf Code (Optional)" : "Shelf Code",,
                                    hintText: "Location of Product",
                                    onPressed: (value) async {
                                      // //debugPrint(
                                      //   'Shelf Code dropdown value selected: $value',
                                      // );
                                      if (value == 'create_new') {
                                        final previousValue = _shelfCode;
                                        await _showCreateNewDialog(
                                          'Shelf Code',
                                          shelfCode,
                                        );
                                        setState(() {
                                          _shelfCode = previousValue;
                                        });
                                        // debugPrint(
                                        //   'After create new dialog, _shelfCode: $_shelfCode',
                                        // );
                                      } else {
                                        setState(() {
                                          _shelfCode = value;
                                        });
                                        // debugPrint(
                                        //   'Updated _shelfCode to: $_shelfCode',
                                        // );
                                      }
                                    },
                                  ),
                                ),
                              ],
                            ),
                            sizedBoxH15(),
                            Column(
                              children: [
                                textFieldHighLight('Purchase Cost (Per Piece)'),
                                textFormField(
                                  _purchaseCostController,
                                  hintText: 'Eg: 4500',
                                  prefixIcon: Icon(
                                    Icons.currency_rupee_outlined,
                                    size: 22,
                                  ),
                                  keyboardType: TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  (value) => value!.isEmpty
                                      ? 'Enter purchase cost'
                                      : null,
                                ),
                              ],
                            ),
                            sizedBoxH15(),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                textFieldHighLight(
                                  'Sale Price (Per Piece / Kg)',
                                ),
                                const SizedBox(height: 6),

                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceEvenly,
                                  children: [
                                    ChoiceChip(
                                      label: const Text('Excluding GST'),
                                      selected: !_priceIncludesGst,
                                      showCheckmark: true,
                                      checkmarkColor: Colors.white,
                                      selectedColor:
                                          ColorTheme.color.chipSelectedColor,
                                      backgroundColor:
                                          ColorTheme.color.chipUnselectedColor,
                                      labelStyle: TextStyle(
                                        color: !_priceIncludesGst
                                            ? Colors.white
                                            : Colors.black87,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      onSelected: (_) {
                                        setState(() {
                                          _priceIncludesGst = false;
                                          _gstFieldsKey = UniqueKey();
                                          _calculatePriceWithGST();
                                        });
                                      },
                                    ),
                                    const SizedBox(width: 10),
                                    ChoiceChip(
                                      label: const Text('Including GST'),
                                      selected: _priceIncludesGst,
                                      showCheckmark: true,
                                      checkmarkColor: Colors.white,
                                      selectedColor:
                                          ColorTheme.color.chipSelectedColor,
                                      backgroundColor:
                                          ColorTheme.color.chipUnselectedColor,
                                      labelStyle: TextStyle(
                                        color: _priceIncludesGst
                                            ? Colors.white
                                            : Colors.black87,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      onSelected: (_) {
                                        setState(() {
                                          _priceIncludesGst = true;
                                          _calculatePriceWithGST();
                                        });
                                      },
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 8),

                                textFormField(
                                  _priceController,
                                  hintText: _priceIncludesGst
                                      ? 'Final price (incl. GST)'
                                      : 'Base price (excl. GST)',
                                  prefixIcon: const Icon(
                                    Icons.currency_rupee_outlined,
                                    size: 22,
                                  ),
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  (value) =>
                                      value!.isEmpty ? 'Enter price' : null,
                                  onChanged: (_) => _calculatePriceWithGST(),
                                ),
                              ],
                            ),

                            sizedBoxH15(),
                            GstFields(
                              key: _gstFieldsKey,
                              isIncludingGst: _priceIncludesGst,
                              onGstChanged: _updateGST,
                              initialCgst: cgst,
                              initialSgst: sgst,
                            ),

                            sizedBoxH15(),
                            Column(
                              children: [
                                googleInterText(
                                  "Base Price: ₹${_basePriceComputed.toStringAsFixed(2)}",
                                  fontSize: 14,
                                ),
                                const SizedBox(height: 4),
                                googleInterText(
                                  "Final Price (incl. GST): ₹${finalPrice.toStringAsFixed(2)}",
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ],
                            ),

                            sizedBoxH15(),
                            StockInputWidget(
                              key: _stockInputKey,
                              onStockChanged: (val) {
                                setState(() {
                                  currentStock = val;
                                });
                                // debugPrint('Stock updated: $currentStock');
                              },
                              onUnitChanged: (unit) {
                                setState(() {
                                  currentUnit = unit;
                                });
                                // debugPrint('Unit updated: $currentUnit');
                              },
                            ),
                            const SizedBox(height: 25),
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
                                    buttonText: _isAdding
                                        ? 'Adding..'
                                        : 'Add Product',
                                    onPressed: _isAdding ? null : _saveProduct,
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
}
