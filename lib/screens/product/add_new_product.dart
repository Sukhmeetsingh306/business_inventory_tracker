import 'dart:convert';

import 'package:business_inventory_app/utils/code/text_code.dart';
import 'package:business_inventory_app/utils/form/textForm_form.dart';
import 'package:business_inventory_app/utils/space_widget_utils.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../api/model/login_model_api.dart';
import '../../utils/fonts/google_fonts_utils.dart';
import '../../utils/theme/color/color_theme.dart';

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

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _stockController = TextEditingController();

  int descriptionCharCount = 0;
  String? _selectedType;
  String? _selectedCode;

  List<String> _productTypes = ['Electronics', 'Clothing', 'Furniture'];
  List<String> _productCodes = ['A123', 'B456', 'C789'];

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _user = widget.user;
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

  void _showCreateNewDialog(String title, List<String> targetList) {
    final TextEditingController controller = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Create New $title'),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            labelText: 'Enter new $title name',
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (controller.text.isNotEmpty) {
                setState(() {
                  targetList.add(controller.text);
                });
                Navigator.pop(context);
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  List<DropdownMenuItem<String>> _buildDropdownItems(
    String label,
    List<String> options,
  ) {
    List<DropdownMenuItem<String>> items = [
      const DropdownMenuItem<String>(
        value: 'create_new',
        child: Text('+ Create New', style: TextStyle(color: Colors.blue)),
      ),
    ];

    items.addAll(
      options.map((opt) {
        return DropdownMenuItem<String>(value: opt, child: Text(opt));
      }).toList(),
    );

    return items;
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
                            Row(
                              children: [Expanded(child: Column(children: [
                                      
                                    ],
                                  ))],
                            ),
                            DropdownButtonFormField<String>(
                              decoration: const InputDecoration(
                                labelText: 'Product Type',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.category_outlined),
                              ),
                              value: _selectedType,
                              items: _buildDropdownItems('Type', _productTypes),
                              onChanged: (value) {
                                if (value == 'create_new') {
                                  _showCreateNewDialog('Type', _productTypes);
                                } else {
                                  setState(() => _selectedType = value);
                                }
                              },
                            ),
                            const SizedBox(height: 20),
                            DropdownButtonFormField<String>(
                              decoration: const InputDecoration(
                                labelText: 'Product Code',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(
                                  Icons.confirmation_number_outlined,
                                ),
                              ),
                              value: _selectedCode,
                              items: _buildDropdownItems('Code', _productCodes),
                              onChanged: (value) {
                                if (value == 'create_new') {
                                  _showCreateNewDialog('Code', _productCodes);
                                } else {
                                  setState(() => _selectedCode = value);
                                }
                              },
                            ),
                            const SizedBox(height: 40),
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
                            ),
                            textFieldHighLight('Price'),
                            textFormField(
                              _priceController,
                              prefixIcon: Icon(
                                Icons.currency_rupee_outlined,
                                size: 22,
                              ),
                              keyboardType: TextInputType.number,
                              (value) =>
                                  value!.isEmpty ? 'Enter product price' : null,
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
