import 'dart:convert';

import 'package:business_inventory_app/api/model/product_model_api.dart';
import 'package:business_inventory_app/utils/code/text_code.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

import '../../globals_variables.dart';

class ProductControllersApi {
  // product_controllers_api.dart
  Future<void> addProduct({
    required BuildContext context,
    required String productName,
    required String productDescription,
    required String productType,
    required String productCode,
    required double productPrice,
    required bool isPriceIncludingGst,
    required double cgst,
    required double sgst,
    required double totalGst,
    required double priceWithGst,
    String? productSelfCode,
    required double productStock,
    required double purchaseCost,
    required String companyName,
    required String unit,
    required String webUri,
  }) async {
    try {
      final product = ProductModelApi(
        id: "",
        name: productName,
        description: productDescription,
        type: productType,
        code: productCode,
        price: productPrice,
        companyName: companyName,
        purchaseCost: purchaseCost,
        cgst: cgst,
        sgst: sgst,
        totalGst: totalGst,
        priceWithGst: priceWithGst,
        stock: productStock,
        unit: unit,
        shelfCode: productSelfCode,
        isPriceIncludingGst: isPriceIncludingGst,
      );

      final pref = await SharedPreferences.getInstance();
      final token = pref.getString('auth_token');
      if (token == null) throw Exception('User not authenticated');

      final response = await http.post(
        Uri.parse('$webUri/product/add-product'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(product.toProduct()),
      );

      final responseData = jsonDecode(response.body);

      if (response.statusCode != 201) {
        // 🔴 Important: throw so UI can react properly
        throw Exception(responseData['message'] ?? 'Add product failed');
      }
    } catch (e) {
      rethrow; // let UI decide how to show it
    }
  }

  Future<List<ProductModelApi>> fetchProducts(BuildContext context) async {
    try {
      final SharedPreferences pref = await SharedPreferences.getInstance();
      final String? token = pref.getString('auth_token');

      // debugPrint('🔍 Fetching products...');
      // debugPrint('Token: ${token != null ? "Present" : "Missing"}');

      if (token == null) throw Exception('User not authenticated');

      final uri = Uri.parse('$webUri/product');
      // debugPrint('Request URL: $uri');

      final response = await http
          .get(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 10));

      // debugPrint('Response status: ${response.statusCode}');
      // debugPrint('Response body: ${response.body}');

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        //debugPrint('Products count: ${data.length}');

        if (data.isEmpty) {
          //debugPrint('⚠️ No products found in database');
          return [];
        }

        final products = data.map((json) {
          // debugPrint('Parsing product: ${json['name']}');
          return ProductModelApi.fromProduct(json);
        }).toList();

        // debugPrint('✅ Successfully fetched ${products.length} products');
        return products;
      } else {
        //debugPrint('❌ Error response: ${response.statusCode}');
        if (context.mounted) {
          final responseData = jsonDecode(response.body);

          showAppSnackBar(
            context,
            responseData['message'] ?? 'Failed to fetch products',
          );
        }
        return [];
      }
    } catch (e) {
      debugPrint('❌ Fetch products error: ${e.toString()}');
      debugPrint('Stack trace: ${StackTrace.current}');
      if (context.mounted) {
        showAppSnackBar(
          context,
          'Failed to connect to server: ${e.toString()}',
        );
      }
      return [];
    }
  }

  Future<ProductModelApi?> fetchProductById(
    BuildContext context,
    String id,
  ) async {
    try {
      final pref = await SharedPreferences.getInstance();
      final token = pref.getString('auth_token');
      if (token == null) throw Exception('User not authenticated');

      final uri = Uri.parse('$webUri/product/$id');
      final response = await http.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return ProductModelApi.fromProduct(data);
      }

      return null;
    } catch (e) {
      debugPrint('Fetch product by id error: $e');
      return null;
    }
  }

  // In product_controllers_api.dart

  Future<void> updateProduct({
    required BuildContext context,
    required String productId,
    required String productName,
    required String productDescription,
    required String productType,
    required String productCode,
    required double productPrice,
    required double cgst,
    required double sgst,
    required bool isPriceIncludingGst,
    required double totalGst,
    required double priceWithGst,
    String? productSelfCode,
    required double productStock,
    required double purchaseCost, // NEW
    required String companyName, // NEW
    required String unit,
    required String webUri,
  }) async {
    try {
      final SharedPreferences pref = await SharedPreferences.getInstance();
      final String? token = pref.getString('auth_token');

      debugPrint('Updating product ID: $productId');
      // debugPrint('New stock: $productStock $unit');

      if (token == null) throw Exception('User not authenticated');

      final updateData = {
        'name': productName,
        'description': productDescription,
        'type': productType,
        'code': productCode,
        'price': productPrice,
        'cgst': cgst,
        'sgst': sgst,
        'totalGst': totalGst,
        'priceWithGst': priceWithGst,
        'isPriceIncludingGst': isPriceIncludingGst,
        'stock': productStock,
        'unit': unit,
        if (productSelfCode != null) 'shelfCode': productSelfCode,
        'purchaseCost': purchaseCost, // NEW FIELD
        'companyName': companyName, // NEW FIELD
      };

      final response = await http
          .put(
            Uri.parse('$webUri/product/$productId'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(updateData),
          )
          .timeout(const Duration(seconds: 10));

      final responseData = jsonDecode(response.body);

      if (response.statusCode == 200) {
        debugPrint('Product updated successfully');
        if (context.mounted) {
          showAppSnackBar(
            context,
            "Product updated successfully!",
            backgroundColor: Colors.green,
          );
        }
      } else {
        if (context.mounted) {
          showAppSnackBar(context, responseData['message'] ?? 'Update failed');
        }
      }
    } catch (e) {
      debugPrint('Update product error: ${e.toString()}');
      if (context.mounted) {
        showAppSnackBar(context, 'Something went wrong. Please try again.');
      }
      rethrow;
    }
  }

  Future<bool> deleteProduct({
    required BuildContext context,
    required String productId,
    required String webUri,
  }) async {
    try {
      final pref = await SharedPreferences.getInstance();
      final token = pref.getString('auth_token');

      if (token == null) throw Exception('User not authenticated');

      final response = await http.delete(
        Uri.parse('$webUri/product/$productId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        if (context.mounted) {
          showAppSnackBar(
            context,
            'Product deleted successfully',
            backgroundColor: Colors.green,
          );
        }
        return true;
      } else {
        if (context.mounted) {
          showAppSnackBar(context, data['message'] ?? 'Delete failed');
        }
        return false;
      }
    } catch (e) {
      debugPrint('Delete product error: $e');
      if (context.mounted) {
        showAppSnackBar(context, 'Failed to delete product');
      }
      return false;
    }
  }
}
