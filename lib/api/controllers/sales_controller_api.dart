// api/controllers/sales_controllers_api.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

import '../model/sales_model_api.dart';

class SalesControllersApi {
  // Create Sale
  // api/controllers/sales_controller_api.dart

  Future<SaleModelApi?> createSale({
    required BuildContext context,
    required String billedTo,
    required List<Map<String, dynamic>> items,
    required Map<String, String> customerDetails,
    required Map<String, dynamic> businessDetails,
    Map<String, String>? shippingDetails,
    Map<String, String>? bankDetails,
    Map<String, dynamic>? paymentDetails,
    String? placeOfSupply,
    String? reverseCharge,
    String? authorizedSignatory,
    String? notes,
    required String webUri,
  }) async {
    try {
      final SharedPreferences pref = await SharedPreferences.getInstance();
      final String? token = pref.getString('auth_token');

      if (token == null) throw Exception('User not authenticated');

      final requestBody = {
        'billedTo': billedTo,
        'items': items,
        'customerDetails': customerDetails,
        'businessDetails': businessDetails,
        if (shippingDetails != null) 'shippingDetails': shippingDetails,
        if (bankDetails != null) 'bankDetails': bankDetails,
        if (paymentDetails != null) 'paymentDetails': paymentDetails,
        if (placeOfSupply != null) 'placeOfSupply': placeOfSupply,
        if (reverseCharge != null) 'reverseCharge': reverseCharge,
        if (authorizedSignatory != null)
          'authorizedSignatory': authorizedSignatory,
        if (notes != null) 'notes': notes,
      };

      debugPrint('Creating sale with ${items.length} items');
      debugPrint('Business PAN: ${businessDetails['panNumber']}');
      debugPrint('Business Phones: ${businessDetails['companyNumber']}');

      final response = await http
          .post(
            Uri.parse('$webUri/sales'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(requestBody),
          )
          .timeout(const Duration(seconds: 15));

      final responseData = jsonDecode(response.body);

      if (response.statusCode == 201 && responseData['success'] == true) {
        // debugPrint(
        //   'Sale created successfully: ${responseData['data']['invoiceNo']}',
        // );

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Sale created! Invoice: ${responseData['data']['invoiceNo']}',
              ),
              backgroundColor: Colors.green,
            ),
          );
        }

        return SaleModelApi.fromJson(responseData['data']);
      } else {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(responseData['message'] ?? 'Create sale failed'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return null;
      }
    } catch (e) {
      debugPrint('Create sale error: ${e.toString()}');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return null;
    }
  }

  // Fetch All Sales
  Future<List<SaleModelApi>> fetchSales({
    required BuildContext context,
    required String webUri,
    String? status,
    String? paymentStatus,
    String? startDate,
    String? endDate,
    int page = 1,
    int limit = 10,
    String? search,
  }) async {
    try {
      final SharedPreferences pref = await SharedPreferences.getInstance();
      final String? token = pref.getString('auth_token');

      if (token == null) throw Exception('User not authenticated');

      // Build query parameters
      final Map<String, String> queryParams = {
        'page': page.toString(),
        'limit': limit.toString(),
      };

      if (status != null) queryParams['status'] = status;
      if (paymentStatus != null) queryParams['paymentStatus'] = paymentStatus;
      if (startDate != null) queryParams['startDate'] = startDate;
      if (endDate != null) queryParams['endDate'] = endDate;
      if (search != null && search.isNotEmpty) queryParams['search'] = search;

      final uri = Uri.parse(
        '$webUri/sales',
      ).replace(queryParameters: queryParams);

      // debugPrint('Fetching sales from: $uri');

      final response = await http
          .get(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);

        if (responseData['success'] == true) {
          final List<dynamic> data = responseData['data'];
          debugPrint('Fetched ${data.length} sales');

          return data.map((json) => SaleModelApi.fromJson(json)).toList();
        }
      }

      if (context.mounted) {
        final responseData = jsonDecode(response.body);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(responseData['message'] ?? 'Failed to fetch sales'),
          ),
        );
      }
      return [];
    } catch (e) {
      debugPrint('Fetch sales error: ${e.toString()}');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to connect: ${e.toString()}')),
        );
      }
      return [];
    }
  }

  // Fetch Single Sale by ID
  Future<SaleModelApi?> fetchSaleById({
    required BuildContext context,
    required String saleId,
    required String webUri,
  }) async {
    try {
      final SharedPreferences pref = await SharedPreferences.getInstance();
      final String? token = pref.getString('auth_token');

      if (token == null) throw Exception('User not authenticated');

      final response = await http
          .get(
            Uri.parse('$webUri/sales/$saleId'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);

        if (responseData['success'] == true) {
          return SaleModelApi.fromJson(responseData['data']);
        }
      }

      return null;
    } catch (e) {
      debugPrint('Fetch sale by ID error: ${e.toString()}');
      return null;
    }
  }

  // Fetch Sales Summary
  Future<Map<String, dynamic>?> fetchSalesSummary({
    required BuildContext context,
    required String webUri,
    String? startDate,
    String? endDate,
  }) async {
    try {
      final SharedPreferences pref = await SharedPreferences.getInstance();
      final String? token = pref.getString('auth_token');

      if (token == null) throw Exception('User not authenticated');

      final Map<String, String> queryParams = {};
      if (startDate != null) queryParams['startDate'] = startDate;
      if (endDate != null) queryParams['endDate'] = endDate;

      final uri = Uri.parse(
        '$webUri/sales/summary',
      ).replace(queryParameters: queryParams);

      final response = await http
          .get(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);

        if (responseData['success'] == true) {
          return responseData['data'];
        }
      }

      return null;
    } catch (e) {
      debugPrint('Fetch sales summary error: ${e.toString()}');
      return null;
    }
  }

  // Update Payment Status
  Future<bool> updatePaymentStatus({
    required BuildContext context,
    required String saleId,
    required double paidAmount,
    required String paymentMethod,
    DateTime? paymentDate,
    required String webUri,
  }) async {
    try {
      final SharedPreferences pref = await SharedPreferences.getInstance();
      final String? token = pref.getString('auth_token');

      if (token == null) throw Exception('User not authenticated');

      final requestBody = {
        'paidAmount': paidAmount,
        'paymentMethod': paymentMethod,
        if (paymentDate != null) 'paymentDate': paymentDate.toIso8601String(),
      };

      final response = await http
          .patch(
            Uri.parse('$webUri/sales/$saleId/payment'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(requestBody),
          )
          .timeout(const Duration(seconds: 10));

      final responseData = jsonDecode(response.body);

      if (response.statusCode == 200 && responseData['success'] == true) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Payment updated successfully'),
              backgroundColor: Colors.green,
            ),
          );
        }
        return true;
      } else {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(responseData['message'] ?? 'Update failed'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return false;
      }
    } catch (e) {
      debugPrint('Update payment error: ${e.toString()}');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to update payment'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return false;
    }
  }

  // Cancel Sale
  Future<bool> cancelSale({
    required BuildContext context,
    required String saleId,
    required String webUri,
  }) async {
    try {
      final SharedPreferences pref = await SharedPreferences.getInstance();
      final String? token = pref.getString('auth_token');

      if (token == null) throw Exception('User not authenticated');

      final response = await http
          .patch(
            Uri.parse('$webUri/sales/$saleId/cancel'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 10));

      final responseData = jsonDecode(response.body);

      if (response.statusCode == 200 && responseData['success'] == true) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Sale cancelled and inventory restored'),
              backgroundColor: Colors.green,
            ),
          );
        }
        return true;
      } else {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(responseData['message'] ?? 'Cancel failed'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return false;
      }
    } catch (e) {
      debugPrint('Cancel sale error: ${e.toString()}');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to cancel sale'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return false;
    }
  }

  // api/controllers/sales_controllers_api.dart

  // Update Sale (Complete Update)
  Future<SaleModelApi?> updateSale({
    required BuildContext context,
    required String saleId,
    required List<Map<String, dynamic>> items,
    required Map<String, String> customerDetails,
    Map<String, dynamic>? paymentDetails,
    String? notes,
    required String webUri,
  }) async {
    try {
      final SharedPreferences pref = await SharedPreferences.getInstance();
      final String? token = pref.getString('auth_token');

      if (token == null) throw Exception('User not authenticated');

      final requestBody = {
        'items': items,
        'customerDetails': customerDetails,
        if (paymentDetails != null) 'paymentDetails': paymentDetails,
        if (notes != null) 'notes': notes,
      };

      //  debugPrint('Updating sale $saleId with ${items.length} items');

      final response = await http
          .put(
            Uri.parse('$webUri/sales/$saleId'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(requestBody),
          )
          .timeout(const Duration(seconds: 15));

      final responseData = jsonDecode(response.body);

      if (response.statusCode == 200 && responseData['success'] == true) {
        // debugPrint(
        //   'Sale updated successfully: ${responseData['data']['invoiceNo']}',
        // );

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Sale updated successfully! Invoice: ${responseData['data']['invoiceNo']}',
              ),
              backgroundColor: Colors.green,
            ),
          );
        }

        return SaleModelApi.fromJson(responseData['data']);
      } else {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(responseData['message'] ?? 'Update sale failed'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return null;
      }
    } catch (e) {
      debugPrint('Update sale error: ${e.toString()}');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return null;
    }
  }

  // Update Sale Status (Mark as Confirmed, Draft, Cancelled, etc.)
  Future<bool> updateSaleStatus({
    required BuildContext context,
    required String saleId,
    required String status, // 'Confirmed', 'Draft', 'Cancelled', 'Returned'
    required String webUri,
  }) async {
    try {
      final SharedPreferences pref = await SharedPreferences.getInstance();
      final String? token = pref.getString('auth_token');

      if (token == null) throw Exception('User not authenticated');

      final requestBody = {'status': status};

      final response = await http
          .patch(
            Uri.parse('$webUri/sales/$saleId/status'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(requestBody),
          )
          .timeout(const Duration(seconds: 10));

      final responseData = jsonDecode(response.body);

      if (response.statusCode == 200 && responseData['success'] == true) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Sale status updated to $status'),
              backgroundColor: Colors.green,
            ),
          );
        }
        return true;
      } else {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(responseData['message'] ?? 'Status update failed'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return false;
      }
    } catch (e) {
      debugPrint('Update sale status error: ${e.toString()}');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to update sale status'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return false;
    }
  }

  // Partial Update Sale (Update specific fields only)
  Future<SaleModelApi?> partialUpdateSale({
    required BuildContext context,
    required String saleId,
    Map<String, String>? customerDetails,
    Map<String, dynamic>? paymentDetails,
    String? notes,
    String? status,
    required String webUri,
  }) async {
    try {
      final SharedPreferences pref = await SharedPreferences.getInstance();
      final String? token = pref.getString('auth_token');

      if (token == null) throw Exception('User not authenticated');

      final requestBody = <String, dynamic>{};

      if (customerDetails != null)
        requestBody['customerDetails'] = customerDetails;
      if (paymentDetails != null)
        requestBody['paymentDetails'] = paymentDetails;
      if (notes != null) requestBody['notes'] = notes;
      if (status != null) requestBody['status'] = status;

      //  debugPrint('Partial updating sale $saleId');

      final response = await http
          .patch(
            Uri.parse('$webUri/sales/$saleId'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(requestBody),
          )
          .timeout(const Duration(seconds: 10));

      final responseData = jsonDecode(response.body);

      if (response.statusCode == 200 && responseData['success'] == true) {
        //debugPrint('Sale partially updated successfully');

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Sale updated successfully'),
              backgroundColor: Colors.green,
            ),
          );
        }

        return SaleModelApi.fromJson(responseData['data']);
      } else {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(responseData['message'] ?? 'Update failed'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return null;
      }
    } catch (e) {
      debugPrint('Partial update sale error: ${e.toString()}');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return null;
    }
  }

  // Delete Sale (Permanently remove)
  Future<bool> deleteSale({
    required BuildContext context,
    required String saleId,
    required String webUri,
  }) async {
    try {
      final SharedPreferences pref = await SharedPreferences.getInstance();
      final String? token = pref.getString('auth_token');

      if (token == null) throw Exception('User not authenticated');

      final response = await http
          .delete(
            Uri.parse('$webUri/sales/$saleId'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 10));

      final responseData = jsonDecode(response.body);

      if (response.statusCode == 200 && responseData['success'] == true) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Sale deleted successfully'),
              backgroundColor: Colors.green,
            ),
          );
        }
        return true;
      } else {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(responseData['message'] ?? 'Delete failed'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return false;
      }
    } catch (e) {
      debugPrint('Delete sale error: ${e.toString()}');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to delete sale'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return false;
    }
  }
}
