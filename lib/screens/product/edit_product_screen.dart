import 'package:business_inventory_app/globals_variables.dart';
import 'package:business_inventory_app/utils/space_widget_utils.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../api/controllers/code_controllers_api.dart';
import '../../api/controllers/product_controllers_api.dart';
import '../../api/model/login_model_api.dart';
import '../../api/model/product_model_api.dart';
import '../../utils/code/text_code.dart';
import '../../utils/fonts/google_fonts_utils.dart';
import '../../utils/form/appTextButton_form.dart';
import '../../utils/form/drop_down_button_form.dart';
import '../../utils/form/textForm_form.dart';
import '../../utils/theme/color/color_theme.dart';
import 'gst_fields.dart';
import 'product_detail_screen.dart';

class EditProductScreen extends StatefulWidget {
  final LoginModelApi user;
  final ProductModelApi product;

  const EditProductScreen({
    super.key,
    required this.user,
    required this.product,
  });

  static String routeName(String companyName, String productId) =>
      '/$companyName/product/$productId/edit';
  static String routePath(String companyName, String productId) =>
      '/$companyName/product/$productId/edit';

  @override
  State<EditProductScreen> createState() => _EditProductScreenState();
}

class _EditProductScreenState extends State<EditProductScreen> {
  LoginModelApi? _user;

  final _formKey = GlobalKey<FormState>();
  final ProductControllersApi _productControllerApi = ProductControllersApi();

  // Text Controllers
  late TextEditingController _nameController;
  late TextEditingController _descriptionController;
  late TextEditingController _companyName;
  late TextEditingController _priceController;
  late TextEditingController _purchaseController;
  late TextEditingController _stockController;

  final TextEditingController _kgController = TextEditingController(text: '0');
  final TextEditingController _gController = TextEditingController(text: '0');
  final TextEditingController _mgController = TextEditingController(text: '0');
  final userCodesController = UserCodesController(webUri: webUri);

  int kg = 0;
  int g = 0;
  int mg = 0;

  List<String> productTypes = [];
  List<String> productCodes = [];
  List<String> shelfCode = [];
  List<String> companyNames = [];

  String? _selectedCompany;
  String? _selectedType;
  String? _selectedCode;
  String? _shelfCode;

  String currentUnit = 'pieces';

  double currentStock = 0.0;
  double cgst = 0.0;
  double sgst = 0.0;
  double totalGST = 0.0;
  double _basePriceComputed = 0.0;

  // Use getter to avoid setState during build
  double get finalPrice {
    final entered = double.tryParse(_priceController.text) ?? 0.0;

    if (_priceIncludesGst) {
      // User entered FINAL price
      return entered;
    } else {
      // User entered BASE price
      return entered + (entered * totalGST / 100);
    }
  }

  Key _gstFieldsKey = UniqueKey();

  bool _isLoading = false;
  bool _isInitialized = false;
  bool _priceIncludesGst = false;

  @override
  void initState() {
    super.initState();
    _initializeControllers();
    _user = widget.user;

    _stockController.text = currentStock.toStringAsFixed(
      currentStock % 1 == 0 ? 0 : 2,
    );

    // 🔑 Delay code fetching until after first frame (important for Web)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadCodes();
    });
  }

  void _initializeControllers() {
    final product = widget.product;

    _nameController = TextEditingController(text: product.name);
    _companyName = TextEditingController(text: product.companyName);
    _descriptionController = TextEditingController(text: product.description);
    _priceController = TextEditingController(text: product.price.toString());
    _stockController = TextEditingController();
    _purchaseController = TextEditingController(
      text: product.purchaseCost.toString(),
    );

    // Set unit and stock taken from DB
    _selectedCompany = product.companyName;
    _selectedType = product.type;
    _selectedCode = product.code;
    _shelfCode = product.shelfCode;

    currentUnit = product.unit;
    currentStock = product.stock;

    // For pieces, set text of _stockController directly to currentStock
    if (currentUnit == 'pieces') {
      _stockController.text = currentStock.toStringAsFixed(
        currentStock % 1 == 0 ? 0 : 2,
      );
    } else {
      final k = currentStock.floor();
      final gVal = ((currentStock - k) * 1000).floor();
      final mVal = (((currentStock - k) * 1000000) - (gVal * 1000)).round();

      _kgController.text = k.toString();
      _gController.text = gVal.toString();
      _mgController.text = mVal.toString();

      // 🔑 Sync controllers into state variables
      kg = k;
      g = gVal;
      mg = mVal;
    }

    cgst = product.cgst;
    sgst = product.sgst;
    totalGST = product.totalGst;

    _isInitialized = true;

    // Restore GST mode exactly as saved
    _priceIncludesGst = product.isPriceIncludingGst;

    // Show the correct value in the field
    _priceController.text = _priceIncludesGst
        ? product.priceWithGst.toStringAsFixed(
            2,
          ) // user had entered final price
        : product.price.toStringAsFixed(2); // user had entered base price

    _calculatePriceWithGST();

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

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    _kgController.dispose();
    _gController.dispose();
    _mgController.dispose();
    _purchaseController.dispose();
    _companyName.dispose();
    super.dispose();
  }

  void _updateGST(double cgstValue, double sgstValue, double totalGstValue) {
    if (!mounted) return;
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
        if (totalGST > 0) {
          _basePriceComputed = entered / (1 + totalGST / 100);
        } else {
          _basePriceComputed = entered;
        }
      } else {
        _basePriceComputed = entered;
      }
    });
  }

  Future<void> _updateProduct() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      try {
        debugPrint('Updating product: ${widget.product.id}');

        await _productControllerApi.updateProduct(
          context: context,
          productId: widget.product.id,
          productName: _nameController.text.trim(),
          productDescription: _descriptionController.text.trim(),
          productType: _selectedType ?? "",
          productCode: _selectedCode ?? "",
          productPrice: double.tryParse(_priceController.text) ?? 0,
          purchaseCost: double.tryParse(_purchaseController.text) ?? 0,
          cgst: cgst,
          sgst: sgst,
          totalGst: totalGST,
          priceWithGst: finalPrice,
          isPriceIncludingGst: _priceIncludesGst, // 🔑 ADD THIS
          productSelfCode: _shelfCode,
          productStock: currentStock,
          unit: currentUnit,
          companyName: _selectedCompany ?? "",
          webUri: webUri,
        );

        if (mounted) {
          setState(() => _isLoading = false);

          if (kIsWeb) {
            context.replace(
              ProductDetailScreen.routeName(
                widget.user.companyName,
                widget.product.id,
              ),
            );
          } else {
            Navigator.pop(context, true);
          }
        }
      } catch (error) {
        debugPrint("Update Product Error: $error");
        if (mounted) {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to update product. Please try again.'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  void _updateTotalWeight() {
    kg = int.tryParse(_kgController.text) ?? 0;
    g = int.tryParse(_gController.text) ?? 0;
    mg = int.tryParse(_mgController.text) ?? 0;

    double totalKg = kg + (g / 1000) + (mg / 1000000);

    setState(() {
      currentStock = totalKg;
      currentUnit = 'kg'; // force unit as weight now
    });
  }

  String _formatTotalWeight() {
    return (kg + (g / 1000) + (mg / 1000000)).toStringAsFixed(6);
  }

  void _incrementStock() {
    setState(() {
      currentStock += (currentUnit == 'pieces' ? 1 : 0.1);
      _stockController.text = currentStock.toStringAsFixed(
        currentStock % 1 == 0 ? 0 : 2,
      );
    });
  }

  void _decrementStock() {
    setState(() {
      if (currentStock > 0) {
        currentStock -= (currentUnit == 'pieces' ? 1 : 0.1);
        if (currentStock < 0) currentStock = 0;
        _stockController.text = currentStock.toStringAsFixed(
          currentStock % 1 == 0 ? 0 : 2,
        );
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

  @override
  Widget build(BuildContext context) {
    if (!_isInitialized) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: AppBar(
        backgroundColor: ColorTheme.color.warehouseBackgroundColor,
        title: googleInterText(
          "Edit Product",
          color: ColorTheme.color.textWhiteColor,
          fontWeight: FontWeight.w700,
          fontSize: 20,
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
                      'Edit ${_nameController.text} in Company',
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
                      padding: const EdgeInsets.all(16.0),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            textFieldHighLight('Product Name'),
                            textFormField(
                              _nameController,
                              hintText: 'Samsung Galaxy S24',
                              prefixIcon: const Icon(
                                Icons.shopping_bag_outlined,
                              ),
                              (value) =>
                                  value!.isEmpty ? 'Enter product name' : null,
                            ),
                            sizedBoxH15(),

                            textFieldHighLight('Description'),
                            textFormField(
                              _descriptionController,
                              hintText: 'Product description',
                              prefixIcon: const Icon(
                                Icons.description_outlined,
                              ),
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
                            ),
                            sizedBoxH15(),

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
                                  child: DropDownButtonForm(
                                    selectedCode: _selectedCode,
                                    productCodes: productCodes,
                                    name: 'HSN Code',
                                    hintText: 'Select HSN Code',
                                    validator: (value) {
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
                                        setState(
                                          () => _selectedCode = previousValue,
                                        );
                                      } else {
                                        setState(() => _selectedCode = value);
                                      }
                                    },
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: DropDownButtonForm(
                                    selectedCode: _shelfCode,
                                    productCodes: shelfCode,
                                    name: "Shelf Codes",
                                    hintText: "Location of Product",
                                    onPressed: (value) async {
                                      if (value == 'create_new') {
                                        final previousValue = _shelfCode;
                                        await _showCreateNewDialog(
                                          'Shelf Code',
                                          shelfCode,
                                        );
                                        setState(
                                          () => _shelfCode = previousValue,
                                        );
                                      } else {
                                        setState(() => _shelfCode = value);
                                      }
                                    },
                                  ),
                                ),
                              ],
                            ),

                            sizedBoxH15(),

                            textFieldHighLight('Purchase Cost(Per Unit)'),
                            textFormField(
                              _purchaseController,
                              (val) =>
                                  val!.isEmpty ? 'Enter purchase cost' : null,
                              hintText: '5000',
                              prefixIcon: const Icon(
                                Icons.currency_rupee_outlined,
                                size: 22,
                              ),
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                            ),
                            sizedBoxH15(),
                            // Price
                            textFieldHighLight(
                              _priceIncludesGst
                                  ? 'Sale Price (Including GST)'
                                  : 'Sale Price (Excluding GST)',
                            ),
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
                              (value) => value!.isEmpty ? 'Enter price' : null,
                              onChanged: (_) => _calculatePriceWithGST(),
                            ),
                            sizedBoxH15(),
                            // GST Fields
                            GstFields(
                              key: _gstFieldsKey,
                              isIncludingGst: _priceIncludesGst,
                              onGstChanged: _updateGST,
                              initialCgst: cgst,
                              initialSgst: sgst,
                            ),

                            sizedBoxH15(),

                            Center(
                              child: Column(
                                children: [
                                  googleInterText(
                                    _priceIncludesGst
                                        ? "Base Price (computed): ₹${_basePriceComputed.toStringAsFixed(2)}"
                                        : "Base Price: ₹${_basePriceComputed.toStringAsFixed(2)}",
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
                            ),

                            sizedBoxH20(),

                            // Stock Management Section
                            Card(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(8),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    googleInterText(
                                      'Stock Management',
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    const SizedBox(height: 16),

                                    // Current Stock Display
                                    Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: Colors.blue.shade50,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: Colors.blue.shade200,
                                        ),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Current Stock',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.blue.shade700,
                                            ),
                                          ),
                                          const SizedBox(height: 8),

                                          // Show UI based on currentUnit
                                          if (currentUnit == 'pieces')
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                Expanded(
                                                  child: Row(
                                                    children: [
                                                      // Decrement Button
                                                      IconButton(
                                                        onPressed:
                                                            _decrementStock,
                                                        icon: const Icon(
                                                          Icons
                                                              .remove_circle_outline,
                                                        ),
                                                        color:
                                                            Colors.red.shade700,
                                                        iconSize: 28,
                                                      ),

                                                      // Editable Stock Field (Connected to Controller)
                                                      Expanded(
                                                        child: TextFormField(
                                                          controller:
                                                              _stockController,
                                                          keyboardType:
                                                              const TextInputType.numberWithOptions(
                                                                decimal: true,
                                                              ),
                                                          textAlign:
                                                              TextAlign.center,
                                                          style:
                                                              const TextStyle(
                                                                fontSize: 22,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .bold,
                                                              ),
                                                          decoration:
                                                              const InputDecoration(
                                                                isDense: true,
                                                                contentPadding:
                                                                    EdgeInsets.symmetric(
                                                                      vertical:
                                                                          8,
                                                                    ),
                                                                border:
                                                                    InputBorder
                                                                        .none,
                                                                enabledBorder:
                                                                    InputBorder
                                                                        .none,
                                                                focusedBorder:
                                                                    InputBorder
                                                                        .none,
                                                                disabledBorder:
                                                                    InputBorder
                                                                        .none,
                                                              ),
                                                          onChanged: (value) {
                                                            final input =
                                                                double.tryParse(
                                                                  value,
                                                                ) ??
                                                                0.0;
                                                            setState(() {
                                                              currentStock =
                                                                  input;
                                                            });
                                                          },
                                                        ),
                                                      ),

                                                      // Increment Button
                                                      IconButton(
                                                        onPressed:
                                                            _incrementStock,
                                                        icon: const Icon(
                                                          Icons
                                                              .add_circle_outline,
                                                        ),
                                                        color: Colors
                                                            .green
                                                            .shade700,
                                                        iconSize: 28,
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                const SizedBox(width: 10),

                                                // Display unit beside it
                                                Text(
                                                  currentUnit,
                                                  style: TextStyle(
                                                    fontSize: 18,
                                                    color: Colors.grey.shade700,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ],
                                            )
                                          else
                                            // Weight input UI: Separate kg, g, mg fields WITHOUT increment/decrement buttons
                                            Row(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      textFieldHighLight("kg"),
                                                      textFormField(
                                                        _kgController,
                                                        hintText: '0',
                                                        prefixIcon: const Icon(
                                                          Icons.scale,
                                                          size: 22,
                                                        ),
                                                        (value) => null,
                                                        onChanged: (value) =>
                                                            _updateTotalWeight(),
                                                        keyboardType:
                                                            const TextInputType.numberWithOptions(
                                                              decimal: false,
                                                            ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      textFieldHighLight("g"),
                                                      textFormField(
                                                        _gController,
                                                        hintText: '0',
                                                        prefixIcon: const Icon(
                                                          Icons.balance,
                                                          size: 22,
                                                        ),
                                                        (value) => null,
                                                        onChanged: (value) =>
                                                            _updateTotalWeight(),
                                                        keyboardType:
                                                            const TextInputType.numberWithOptions(
                                                              decimal: false,
                                                            ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      textFieldHighLight("mg"),
                                                      textFormField(
                                                        _mgController,
                                                        hintText: '0',
                                                        prefixIcon: const Icon(
                                                          Icons
                                                              .monitor_weight_outlined,
                                                          size: 22,
                                                        ),
                                                        (value) => null,
                                                        onChanged: (value) =>
                                                            _updateTotalWeight(),
                                                        keyboardType:
                                                            const TextInputType.numberWithOptions(
                                                              decimal: false,
                                                            ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),

                                          const SizedBox(height: 12),

                                          // Total weight display for weight,
                                          if (currentUnit != 'pieces')
                                            Center(
                                              child: Text(
                                                "Total Weight: ${_formatTotalWeight()} kg",
                                                style: const TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            sizedBoxH20(),

                            // // Shelf Code
                            // if (_shelfCode != null && _shelfCode!.isNotEmpty) ...[
                            //   textFieldHighLight('Shelf Location'),
                            //   Container(
                            //     padding: const EdgeInsets.symmetric(
                            //       horizontal: 12,
                            //       vertical: 16,
                            //     ),
                            //     decoration: BoxDecoration(
                            //       color: Colors.grey.shade100,
                            //       borderRadius: BorderRadius.circular(8),
                            //       border: Border.all(color: Colors.grey.shade300),
                            //     ),
                            //     child: Row(
                            //       children: [
                            //         const Icon(Icons.location_on_outlined, size: 20),
                            //         const SizedBox(width: 8),
                            //         Text(_shelfCode!),
                            //       ], v
                            //     ),
                            //   ),
                            //   sizedBoxH20(),
                            // ],

                            // Update Button
                            SizedBox(
                              width: double.infinity,
                              height: 50,
                              child: ElevatedButton(
                                onPressed: _isLoading ? null : _updateProduct,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor:
                                      ColorTheme.color.warehouseBackgroundColor,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                child: _isLoading
                                    ? const SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : googleInterText(
                                        'Update Product',
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white,
                                      ),
                              ),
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
