import 'dart:convert';

import 'package:business_inventory_app/utils/code/text_code.dart';
import 'package:business_inventory_app/utils/form/textForm_form.dart';
import 'package:business_inventory_app/utils/space_widget_utils.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../api/model/login_model_api.dart';
import '../../utils/fonts/google_fonts_utils.dart';
import '../../utils/form/appTextButton_form.dart';
import '../../utils/theme/color/color_theme.dart';
import 'stock_product.dart';

class AddNewProduct extends StatefulWidget {
  final LoginModelApi user;

  const AddNewProduct({super.key, required this.user});

  static String routeName(String companyName) =>
      '/$companyName/product/add-product';
  static String routePath(String companyName) =>
      '/$companyName/product/add-product';

  @override
  State<AddNewProduct> createState() => _AddNewProductState();
}

class _AddNewProductState extends State<AddNewProduct> {
  LoginModelApi? _user;
  List<Map<String, dynamic>> _savedProducts = [];

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _stockController = TextEditingController();
  final TextEditingController _selfController = TextEditingController();

  int currentStock = 0;
  int descriptionCharCount = 0;

  String? _selectedType;
  String? _selectedCode;
  String? _selfCode;

  List<String> productTypes = ['Electronics', 'Clothing', 'Furniture'];
  List<String> productCodes = ['A123', 'B456', 'C789'];
  List<String> selfCode = ['A123', 'B456', 'C789'];

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _user = widget.user;
    currentStock = int.tryParse(_stockController.text) ?? 0;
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

  Future<void> _showCreateNewDialog(
    String title,
    List<String> targetList,
  ) async {
    final TextEditingController controller = TextEditingController();

    final newValue = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: googleInterText('New $title'),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            labelText: 'New $title name',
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
                onPressed: () {
                  if (controller.text.isNotEmpty) {
                    Navigator.pop(
                      context,
                      controller.text,
                    ); // return the new value
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );

    // Only update dropdown list when user adds something
    if (newValue != null && newValue.isNotEmpty) {
      setState(() {
        targetList.add(newValue);
      });
    }
  }

  List<DropdownMenuItem<String>> _buildDropdownItems(
    String label,
    List<String> options,
  ) {
    List<DropdownMenuItem<String>> items = [
      DropdownMenuItem<String>(
        value: 'create_new',
        child: Text(
          '+ Create New',
          style: TextStyle(color: ColorTheme.color.warehouseBackgroundColor),
        ),
      ),
    ];

    items.addAll(
      options.map((opt) {
        return DropdownMenuItem<String>(value: opt, child: Text(opt));
      }).toList(),
    );

    return items;
  }

  void _saveProduct() {
    if (_formKey.currentState!.validate()) {
      // Prepare product map
      final Map<String, dynamic> newProduct = {
        'name': _nameController.text.trim(),
        'description': _descriptionController.text.trim(),
        'type': _selectedType,
        'code': _selectedCode,
        'price': double.tryParse(_priceController.text) ?? 0,
        'stock': currentStock,
      };

      setState(() {
        _savedProducts.add(newProduct);

        // Clear all inputs
        _nameController.clear();
        _descriptionController.clear();
        _priceController.clear();
        _stockController.text = '0'; // reset stock quantity also
        _selectedType = null;
        _selectedCode = null;
        currentStock = 0;
      });

      // Show snackbar confirmation
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Product added successfully!'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _clearForm() {
    setState(() {
      _nameController.clear();
      _descriptionController.clear();
      _priceController.clear();
      _stockController.text = '0'; // Reset stock quantity controller
      _selectedType = null;
      _selectedCode = null;
      currentStock = 0;
      // If you have other state variables, reset them here as well
    });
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
                                } else if (value.length < 10) {
                                  return 'Minimum 50 characters required';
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
                            textFieldHighLight('Product Type'),
                            DropdownButtonFormField<String>(
                              isExpanded: true,
                              decoration: InputDecoration(
                                hintText: 'Select Product Type',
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
                                prefixIcon: Icon(Icons.category_outlined),
                              ),
                              initialValue: _selectedType,
                              items: _buildDropdownItems(
                                'Product Type',
                                productTypes,
                              ),
                              onChanged: (value) async {
                                if (value == 'create_new') {
                                  final previousValue = _selectedType;
                                  await _showCreateNewDialog(
                                    'Product Type',
                                    productTypes,
                                  );
                                  setState(() {
                                    _selectedType = previousValue;
                                  });
                                } else {
                                  setState(() {
                                    _selectedType = value;
                                  });
                                }
                              },
                            ),
                            sizedBoxH15(),
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    children: [
                                      textFieldHighLight('Product Code'),
                                      DropdownButtonFormField<String>(
                                        isExpanded: true, // Prevent overflow
                                        decoration: InputDecoration(
                                          hintText: 'Select Product Code',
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
                                          prefixIcon: Icon(
                                            Icons.category_outlined,
                                          ),
                                        ),
                                        initialValue: _selectedCode,
                                        items: _buildDropdownItems(
                                          'Product Code',
                                          productCodes,
                                        ),
                                        onChanged: (value) async {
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
                                  child: Column(
                                    children: [
                                      textFieldHighLight('Price (Per Piece)'),
                                      textFormField(
                                        _priceController,
                                        hintText: '6000',
                                        prefixIcon: Icon(
                                          Icons.currency_rupee_outlined,
                                          size: 22,
                                        ),
                                        keyboardType: TextInputType.number,
                                        (value) => value!.isEmpty
                                            ? 'Enter product price'
                                            : null,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 15),
                            textFieldHighLight('Self Code'),
                            textFormField(_selfController, validator),
                            sizedBoxH15(),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                textFieldHighLight('Stock'),
                                const SizedBox(width: 10),
                                StockQuantityField(
                                  controller: _stockController,
                                  onChanged: (val) {
                                    setState(() {
                                      currentStock = val;
                                    });
                                  },
                                ),
                              ],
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
                                    buttonText: 'Add Product',
                                    onPressed: _saveProduct,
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

/**

 ElevatedButton.icon(
                              icon: const Icon(Icons.save),
                              label: const Text('Save Product'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.deepPurple,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 40,
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(30),
                                ),
                              ),
                              onPressed: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Type: $_selectedType | Code: $_selectedCode',
                                      style: const TextStyle(
                                        color: Colors.white,
                                      ),
                                    ),
                                    backgroundColor: Colors.green,
                                  ),
                                );
                              },
                            ), */
