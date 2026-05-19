// api/controllers/sales_controllers_api.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

import '../../utils/code/text_code.dart';
import '../model/sale_return_model_api.dart';
import '../model/sales_model_api.dart';
import 'session_controller_api.dart';

Future<void> Function(BuildContext context) handleSessionExpired =
    SessionControllerApi().handleSessionExpired;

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
    String? customerId,
    String? placeOfSupply,
    String? reverseCharge,
    String? authorizedSignatory,
    String? notes,
    double? useCreditAmount,
    required String webUri,
  }) async {
    try {
      final SharedPreferences pref = await SharedPreferences.getInstance();
      final String? token = pref.getString('auth_token');

      if (context.mounted) {
        if (token == null) {
          await handleSessionExpired(context);
          throw Exception('SESSION_EXPIRED');
        }
      }

      final requestBody = {
        'billedTo': billedTo,
        'items': items,
        'customerDetails': customerDetails,
        'businessDetails': businessDetails,

        if (customerId != null) 'customerId': customerId,
        if (shippingDetails != null) 'shippingDetails': shippingDetails,
        if (bankDetails != null) 'bankDetails': bankDetails,
        if (paymentDetails != null) 'paymentDetails': paymentDetails,
        if (placeOfSupply != null) 'placeOfSupply': placeOfSupply,
        if (reverseCharge != null) 'reverseCharge': reverseCharge,
        if (authorizedSignatory != null)
          'authorizedSignatory': authorizedSignatory,
        if (notes != null) 'notes': notes,

        if (useCreditAmount != null) 'useCreditAmount': useCreditAmount,
      };

      // debugPrint('Creating sale with ${items.length} items');
      // debugPrint('Business PAN: ${businessDetails['panNumber']}');
      // debugPrint('Business Phones: ${businessDetails['companyNumber']}');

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

      if (context.mounted) {
        if (response.statusCode == 401 || response.body.startsWith('<')) {
          await handleSessionExpired(context);
          throw Exception('SESSION_EXPIRED');
        }
      }

      if (response.statusCode == 201 && responseData['success'] == true) {
        // debugPrint(
        //   'Sale created successfully: ${responseData['data']['invoiceNo']}',
        // );

        if (context.mounted) {
          showAppSnackBar(
            context,
            'Sale created! Invoice: ${responseData['data']['invoiceNo']}',
            backgroundColor: Colors.green,
          );
        }

        return SaleModelApi.fromJson(responseData['data']);
      } else {
        debugPrint('Status: ${response.statusCode}');
        debugPrint('Body: ${response.body}');

        if (context.mounted) {
          showAppSnackBar(
            context,
            responseData['message'] ?? 'Create sale failed',
          );
        }
        return null;
      }
    } catch (e) {
      debugPrint('Create sale error: ${e.toString()}');
      if (context.mounted) {
        showAppSnackBar(context, 'Error: ${e.toString()}');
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

      if (context.mounted) {
        if (token == null) {
          await handleSessionExpired(context);
          throw Exception('SESSION_EXPIRED');
        }
      }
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
      if (context.mounted) {
        if (response.statusCode == 401 || response.body.startsWith('<')) {
          await handleSessionExpired(context);
          throw Exception('SESSION_EXPIRED');
        }
      }
      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);

        if (responseData['success'] == true) {
          final List<dynamic> data = responseData['data'];
          //debugPrint('Fetched ${data.length} sales');

          return data.map((json) => SaleModelApi.fromJson(json)).toList();
        }
      }

      if (context.mounted) {
        final responseData = jsonDecode(response.body);
        showAppSnackBar(
          context,
          responseData['message'] ?? 'Failed to fetch sales',
        );
      }
      return [];
    } catch (e) {
      debugPrint('Fetch sales error: ${e.toString()}');
      if (context.mounted) {
        showAppSnackBar(context, 'Failed to connect: ${e.toString()}');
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

      if (context.mounted) {
        if (token == null) {
          await handleSessionExpired(context);
          throw Exception('SESSION_EXPIRED');
        }
      }

      final response = await http
          .get(
            Uri.parse('$webUri/sales/$saleId'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 10));

      if (context.mounted) {
        if (response.statusCode == 401 || response.body.startsWith('<')) {
          await handleSessionExpired(context);
          throw Exception('SESSION_EXPIRED');
        }
      }

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        // print("FETCH SALE RESPONSE: $data");

        if (data is List) {
          if (data.isEmpty) return null;

          return SaleModelApi.fromJson(data.first);
        }

        if (data is Map<String, dynamic>) {
          /// if wrapped response
          if (data.containsKey("data")) {
            return SaleModelApi.fromJson(data["data"]);
          }

          return SaleModelApi.fromJson(data);
        }
        return null;
        //if (responseData['success'] == true) {
        //return SaleModelApi.fromJson(responseData['data']);
        //}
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

      if (context.mounted) {
        if (token == null) {
          await handleSessionExpired(context);
          throw Exception('SESSION_EXPIRED');
        }
      }

      /// Build query params safely
      final Map<String, String> queryParams = {};

      if (startDate != null && startDate.isNotEmpty) {
        queryParams['startDate'] = startDate;
      }

      if (endDate != null && endDate.isNotEmpty) {
        queryParams['endDate'] = endDate;
      }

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
          .timeout(const Duration(seconds: 15));

      if (context.mounted) {
        if (response.statusCode == 401 || response.body.startsWith('<')) {
          await handleSessionExpired(context);
          throw Exception('SESSION_EXPIRED');
        }
      }

      if (response.statusCode == 200) {
        final Map<String, dynamic> responseData = jsonDecode(response.body);

        if (responseData['success'] == true && responseData['data'] != null) {
          final summary = Map<String, dynamic>.from(responseData['data']);

          /// Ensure all keys exist (prevents UI crash)
          return {
            "totalSales": summary["totalSales"] ?? 0,
            "totalRevenue": (summary["totalRevenue"] ?? 0).toDouble(),
            "totalPaid": (summary["totalPaid"] ?? 0).toDouble(),
            "totalDue": (summary["totalDue"] ?? 0).toDouble(),
            "totalQuantitySold": (summary["totalQuantitySold"] ?? 0).toDouble(),
            "totalTaxCollected": (summary["totalTaxCollected"] ?? 0).toDouble(),

            /// cancelled metrics
            "cancelledSalesCount": summary["cancelledSalesCount"] ?? 0,
            "cancelledRevenue": (summary["cancelledRevenue"] ?? 0).toDouble(),
            "cancelledQuantity": (summary["cancelledQuantity"] ?? 0).toDouble(),

            /// net
            "netRevenue": (summary["netRevenue"] ?? 0).toDouble(),
          };
        }
      }

      return null;
    } catch (e) {
      debugPrint("❌ Fetch sales summary error: $e");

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

      if (context.mounted) {
        if (token == null) {
          await handleSessionExpired(context);
          throw Exception('SESSION_EXPIRED');
        }
      }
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

      if (context.mounted) {
        if (response.statusCode == 401 || response.body.startsWith('<')) {
          await handleSessionExpired(context);
          throw Exception('SESSION_EXPIRED');
        }
      }

      if (response.statusCode == 200 && responseData['success'] == true) {
        if (context.mounted) {
          showAppSnackBar(
            context,
            'Payment updated successfully',
            backgroundColor: Colors.green,
          );
        }
        return true;
      } else {
        if (context.mounted) {
          showAppSnackBar(context, responseData['message'] ?? 'Update failed');
        }
        return false;
      }
    } catch (e) {
      debugPrint('Update payment error: ${e.toString()}');
      if (context.mounted) {
        showAppSnackBar(context, 'Failed to update payment');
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

      if (context.mounted) {
        if (token == null) {
          await handleSessionExpired(context);
          throw Exception('SESSION_EXPIRED');
        }
      }

      final url = '$webUri/sales/$saleId/cancel';

      debugPrint("Cancel URL: $url");

      final response = await http.patch(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      final responseData = jsonDecode(response.body);

      if (context.mounted) {
        if (response.statusCode == 401 || response.body.startsWith('<')) {
          await handleSessionExpired(context);
          throw Exception('SESSION_EXPIRED');
        }
      }

      if (response.statusCode == 200 && responseData['success'] == true) {
        if (context.mounted) {
          showAppSnackBar(
            context,
            'Sale cancelled and inventory restored',
            backgroundColor: Colors.green,
          );
        }
        return true;
      } else {
        if (context.mounted) {
          showAppSnackBar(context, responseData['message'] ?? 'Cancel failed');
        }
        return false;
      }
    } catch (e) {
      debugPrint('Cancel sale error: ${e.toString()}');
      if (context.mounted) {
        showAppSnackBar(context, 'Failed to cancel sale');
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
    String? adjustmentType,
    String? adjustmentPaymentMethod,
    required String webUri,
  }) async {
    try {
      final SharedPreferences pref = await SharedPreferences.getInstance();
      final String? token = pref.getString('auth_token');

      if (context.mounted) {
        if (token == null) {
          await handleSessionExpired(context);
          throw Exception('SESSION_EXPIRED');
        }
      }

      final requestBody = {
        'items': items,
        'customerDetails': customerDetails,
        if (paymentDetails != null) 'paymentDetails': paymentDetails,
        if (notes != null) 'notes': notes,
        if (adjustmentType != null) 'adjustmentType': adjustmentType,
        if (adjustmentPaymentMethod != null)
          'adjustmentPaymentMethod': adjustmentPaymentMethod,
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

      if (context.mounted) {
        if (response.statusCode == 401 || response.body.startsWith('<')) {
          await handleSessionExpired(context);
          throw Exception('SESSION_EXPIRED');
        }
      }

      if (response.statusCode == 200 && responseData['success'] == true) {
        // debugPrint(
        //   'Sale updated successfully: ${responseData['data']['invoiceNo']}',
        // );

        if (context.mounted) {
          showAppSnackBar(
            context,
            'Sale updated successfully! Invoice: ${responseData['data']['invoiceNo']}',
            backgroundColor: Colors.green,
          );
        }

        return SaleModelApi.fromJson(responseData['data']);
      } else {
        if (context.mounted) {
          showAppSnackBar(
            context,
            responseData['message'] ?? 'Update sale failed',
          );
        }
        return null;
      }
    } catch (e) {
      debugPrint('Update sale error: ${e.toString()}');
      if (context.mounted) {
        showAppSnackBar(context, 'Error: ${e.toString()}');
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

      if (context.mounted) {
        if (token == null) {
          await handleSessionExpired(context);
          throw Exception('SESSION_EXPIRED');
        }
      }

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

      if (context.mounted) {
        if (response.statusCode == 401 || response.body.startsWith('<')) {
          await handleSessionExpired(context);
          throw Exception('SESSION_EXPIRED');
        }
      }

      if (response.statusCode == 200 && responseData['success'] == true) {
        if (context.mounted) {
          showAppSnackBar(
            context,
            'Sale status updated to $status',
            backgroundColor: Colors.green,
          );
        }
        return true;
      } else {
        if (context.mounted) {
          showAppSnackBar(
            context,
            responseData['message'] ?? 'Status update failed',
          );
        }
        return false;
      }
    } catch (e) {
      debugPrint('Update sale status error: ${e.toString()}');
      if (context.mounted) {
        showAppSnackBar(context, 'Failed to update sale status');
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

      if (context.mounted) {
        if (token == null) {
          await handleSessionExpired(context);
          throw Exception('SESSION_EXPIRED');
        }
      }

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

      if (context.mounted) {
        if (response.statusCode == 401 || response.body.startsWith('<')) {
          await handleSessionExpired(context);
          throw Exception('SESSION_EXPIRED');
        }
      }

      if (response.statusCode == 200 && responseData['success'] == true) {
        //debugPrint('Sale partially updated successfully');

        if (context.mounted) {
          showAppSnackBar(
            context,
            'Sale updated successfully',
            backgroundColor: Colors.green,
          );
        }

        return SaleModelApi.fromJson(responseData['data']);
      } else {
        if (context.mounted) {
          showAppSnackBar(context, responseData['message'] ?? 'Update failed');
        }
        return null;
      }
    } catch (e) {
      debugPrint('Partial update sale error: ${e.toString()}');
      if (context.mounted) {
        showAppSnackBar(context, 'Error: ${e.toString()}');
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

      if (context.mounted) {
        if (token == null) {
          await handleSessionExpired(context);
          throw Exception('SESSION_EXPIRED');
        }
      }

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

      if (context.mounted) {
        if (response.statusCode == 401 || response.body.startsWith('<')) {
          await handleSessionExpired(context);
          throw Exception('SESSION_EXPIRED');
        }
      }

      if (response.statusCode == 200 && responseData['success'] == true) {
        if (context.mounted) {
          showAppSnackBar(
            context,
            'Sale deleted successfully',
            backgroundColor: Colors.green,
          );
        }
        return true;
      } else {
        if (context.mounted) {
          showAppSnackBar(context, responseData['message'] ?? 'Delete failed');
        }
        return false;
      }
    } catch (e) {
      debugPrint('Delete sale error: ${e.toString()}');
      if (context.mounted) {
        showAppSnackBar(context, 'Failed to delete sale');
      }
      return false;
    }
  }

  Future<SaleReturnModelApi?> createSaleReturn({
    required BuildContext context,
    required String saleId,
    required List<Map<String, dynamic>> items,
    required double totalReturnAmount,
    required String refundType,
    String? refundMethod,
    String? customerId,
    required String reason,
    required String webUri,
  }) async {
    try {
      final SharedPreferences pref = await SharedPreferences.getInstance();
      final String? token = pref.getString('auth_token');

      if (context.mounted) {
        if (token == null) {
          await handleSessionExpired(context);
          throw Exception('SESSION_EXPIRED');
        }
      }

      final requestBody = {
        "items": items,
        "totalReturnAmount": totalReturnAmount,
        "refundType": refundType,
        "reason": reason,
        if (refundMethod != null) "refundMethod": refundMethod,
        if (customerId != null) "customerId": customerId,
      };

      final response = await http
          .post(
            Uri.parse('$webUri/sales/$saleId/return'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(requestBody),
          )
          .timeout(const Duration(seconds: 15));

      final responseData = jsonDecode(response.body);

      if (context.mounted) {
        if (response.statusCode == 401 || response.body.startsWith('<')) {
          await handleSessionExpired(context);
          throw Exception('SESSION_EXPIRED');
        }
      }

      if (response.statusCode == 201 && responseData['success'] == true) {
        if (context.mounted) {
          showAppSnackBar(
            context,
            "Return processed successfully",
            backgroundColor: Colors.green,
          );
        }

        return SaleReturnModelApi.fromJson(responseData['data']['return']);
      } else {
        if (context.mounted) {
          showAppSnackBar(context, responseData['message'] ?? 'Return failed');
        }
        return null;
      }
    } catch (e) {
      debugPrint('Create sale return error: ${e.toString()}');

      if (context.mounted) {
        showAppSnackBar(context, 'Error: ${e.toString()}');
      }

      return null;
    }
  }

  Future<List<SaleReturnModelApi>> fetchSaleReturns({
    required BuildContext context,
    required String saleId,
    required String webUri,
  }) async {
    try {
      final pref = await SharedPreferences.getInstance();
      final token = pref.getString('auth_token');

      if (context.mounted) {
        if (token == null) {
          await handleSessionExpired(context);
          throw Exception('SESSION_EXPIRED');
        }
      }

      final response = await http.get(
        Uri.parse('$webUri/sales/$saleId/returns'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      final data = jsonDecode(response.body);

      if (context.mounted) {
        if (response.statusCode == 401 || response.body.startsWith('<')) {
          await handleSessionExpired(context);
          throw Exception('SESSION_EXPIRED');
        }
      }

      if (response.statusCode == 200 && data['success']) {
        return (data['data'] as List)
            .map((e) => SaleReturnModelApi.fromJson(e))
            .toList();
      }

      return [];
    } catch (e) {
      debugPrint("Fetch returns error: $e");
      return [];
    }
  }

  Future<List<SaleReturnModelApi>> fetchCustomerReturns({
    required BuildContext context,
    required String customerId,
    required String webUri,
  }) async {
    try {
      final pref = await SharedPreferences.getInstance();
      final token = pref.getString('auth_token');

      if (context.mounted) {
        if (token == null) {
          await handleSessionExpired(context);
          throw Exception('SESSION_EXPIRED');
        }
      }

      final response = await http.get(
        Uri.parse('$webUri/customers/$customerId/returns'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      final data = jsonDecode(response.body);

      if (context.mounted) {
        if (response.statusCode == 401 || response.body.startsWith('<')) {
          await handleSessionExpired(context);
          throw Exception('SESSION_EXPIRED');
        }
      }

      if (response.statusCode == 200 && data['success']) {
        return (data['data'] as List)
            .map((e) => SaleReturnModelApi.fromJson(e))
            .toList();
      }

      return [];
    } catch (e) {
      debugPrint("Fetch customer returns error: $e");
      return [];
    }
  }

  Future<SaleReturnModelApi?> fetchReturnById({
    required BuildContext context,
    required String returnId,
    required String webUri,
  }) async {
    try {
      final pref = await SharedPreferences.getInstance();
      final token = pref.getString('auth_token');

      if (context.mounted) {
        if (token == null) {
          await handleSessionExpired(context);
          throw Exception('SESSION_EXPIRED');
        }
      }

      final response = await http.get(
        Uri.parse('$webUri/returns/$returnId'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      final data = jsonDecode(response.body);

      if (context.mounted) {
        if (response.statusCode == 401 || response.body.startsWith('<')) {
          await handleSessionExpired(context);
          throw Exception('SESSION_EXPIRED');
        }
      }

      if (response.statusCode == 200 && data['success']) {
        return SaleReturnModelApi.fromJson(data['data']);
      }

      if (response.body.startsWith("<!DOCTYPE")) {
        throw Exception("Invalid API response (HTML instead of JSON)");
      }
      return null;
    } catch (e) {
      debugPrint("Fetch return by ID error: $e");
      return null;
    }
  }
}
