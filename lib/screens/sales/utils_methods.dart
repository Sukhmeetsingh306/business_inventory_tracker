import 'package:flutter/material.dart';

import '../../api/model/product_model_api.dart';
import '../../utils/code/text_code.dart';
import '../../utils/fonts/google_fonts_utils.dart';
import '../../utils/form/appTextButton_form.dart';
import '../../utils/form/textForm_form.dart';

Future<void> showAddNewProductDialog({
  required BuildContext context,
  required List<ProductModelApi> availableProducts,
  required List<Map<String, dynamic>> selectedItems,
  required VoidCallback calculate,
  required Function(VoidCallback fn) setState,
}) async {
  ProductModelApi? selectedProduct;
  double quantity = 1.0;
  double sellingPrice = 0.0;

  // Search functionality
  List<ProductModelApi> filteredProducts = availableProducts;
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
                    // ✅ SEARCHABLE PRODUCT SELECTOR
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
                                      filteredProducts = availableProducts;
                                    });
                                  },
                                )
                              : null,
                          onChanged: (value) {
                            setDialogState(() {
                              if (value.isEmpty) {
                                filteredProducts = availableProducts;
                              } else {
                                filteredProducts = availableProducts.where((
                                  product,
                                ) {
                                  final searchLower = value.toLowerCase();
                                  final nameLower = product.name.toLowerCase();
                                  final codeLower = product.code.toLowerCase();
                                  final typeLower = product.type.toLowerCase();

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
                              border: Border.all(color: Colors.green.shade200),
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
                                        'Stock: ${selectedProduct!.stock} ${selectedProduct!.unit} | Price: ₹${selectedProduct!.price}',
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
                                          'Stock: ${product.stock} ${product.unit} | ₹${product.price}',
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
                                                      BorderRadius.circular(4),
                                                  border: Border.all(
                                                    color: Colors.red,
                                                  ),
                                                ),
                                                child: Text(
                                                  'Out of Stock',
                                                  style: TextStyle(
                                                    fontSize: 10,
                                                    color: Colors.red,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              )
                                            : null,
                                        onTap: isOutOfStock
                                            ? null
                                            : () {
                                                setDialogState(() {
                                                  selectedProduct = product;
                                                  sellingPrice = product.price;
                                                  priceController.text = product
                                                      .price
                                                      .toString();
                                                  searchController.clear();
                                                  filteredProducts =
                                                      availableProducts;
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
                    textFieldHighLight('Quantity'),
                    textFormField(
                      quantityController,
                      focusNode: quantityFocusNode,
                      hintText: selectedProduct != null
                          ? 'Available: ${selectedProduct!.stock} ${selectedProduct!.unit}'
                          : 'Enter quantity',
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
                            isFirstFocus = true; // Reset for next time
                          });
                        }
                      },
                      (value) => value!.isEmpty ? 'Enter Quantity' : null,
                    ),

                    const SizedBox(height: 15),

                    // Selling Price Input
                    textFieldHighLight('Selling Price (Per Unit)'),
                    textFormField(
                      priceController,
                      (value) => value!.isEmpty ? 'Enter Selling Price' : null,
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
                              content: Text('Quantity must be greater than 0'),
                            ),
                          );
                          return;
                        }

                        if (quantity > selectedProduct!.stock) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Insufficient stock! Available: ${selectedProduct!.stock} ${selectedProduct!.unit}',
                              ),
                            ),
                          );
                          return;
                        }

                        setState(() {
                          selectedItems.add({
                            'productId': selectedProduct!.id,
                            'quantity': quantity,
                            'description': selectedProduct!.name,
                            'sellingPrice': sellingPrice,
                            'product': selectedProduct,
                          });
                          calculate;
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
