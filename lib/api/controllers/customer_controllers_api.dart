import 'dart:convert';
import 'package:http/http.dart' as http;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../utils/code/text_code.dart';
import '../model/customer_model_api.dart';
import '../model/sale_return_model_api.dart';
import '../model/sales_model_api.dart';
import 'session_controller_api.dart';

Future<void> Function(BuildContext context) handleSessionExpired =
    SessionControllerApi().handleSessionExpired;

class CustomerControllersApi {
  Future<Map<String, dynamic>?> getOrCreateCustomer({
    required BuildContext context,
    required String name,
    required String phone,
    required String webUri,
  }) async {
    try {
      final pref = await SharedPreferences.getInstance();
      final token = pref.getString("auth_token");

      if (context.mounted) {
        if (token == null) {
          await handleSessionExpired(context);
          throw Exception('SESSION_EXPIRED');
        }
      }

      final response = await http.post(
        Uri.parse("$webUri/customers/get-or-create"),
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
        body: jsonEncode({"name": name, "phone": phone}),
      );

      final data = jsonDecode(response.body);

      if (context.mounted) {
        if (response.statusCode == 401 || response.body.startsWith('<')) {
          await handleSessionExpired(context);
          throw Exception('SESSION_EXPIRED');
        }
      }

      if (response.statusCode == 200 && data["success"] == true) {
        return data["customer"];
      }

      return null;
    } catch (e) {
      debugPrint("Customer fetch/create error: $e");
      return null;
    }
  }

  Future<Map<String, dynamic>?> createCustomer({
    required BuildContext context,
    required CustomerModelApi customer,
    required String webUri,
  }) async {
    try {
      final pref = await SharedPreferences.getInstance();
      final token = pref.getString("auth_token");

      if (context.mounted) {
        if (token == null) {
          await handleSessionExpired(context);
          throw Exception('SESSION_EXPIRED');
        }
      }

      final response = await http.post(
        Uri.parse("$webUri/customers"),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token",
        },
        body: jsonEncode(customer.toJson()),
      );

      final data = jsonDecode(response.body);

      if (context.mounted) {
        if (response.statusCode == 401 || response.body.startsWith('<')) {
          await handleSessionExpired(context);
          throw Exception('SESSION_EXPIRED');
        }
      }

      if (response.statusCode == 201 && data["success"] == true) {
        if (context.mounted) {
          showAppSnackBar(
            context,
            "Customer created successfully",
            backgroundColor: Colors.green,
          );
        }
        return data["customer"];
      }

      if (context.mounted) {
        showAppSnackBar(context, data["message"] ?? "Customer creation failed");
      }

      return null;
    } catch (e) {
      debugPrint("Create customer error: $e");
      return null;
    }
  }

  Future<Map<String, dynamic>?> getCustomerAccount({
    required BuildContext context,
    required String customerId,
    required String webUri,
  }) async {
    try {
      final pref = await SharedPreferences.getInstance();
      final token = pref.getString("auth_token");

      if (context.mounted) {
        if (token == null) {
          await handleSessionExpired(context);
          throw Exception('SESSION_EXPIRED');
        }
      }

      final response = await http.get(
        Uri.parse("$webUri/customers/$customerId/account"),
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
      );

      final data = jsonDecode(response.body);

      if (context.mounted) {
        if (response.statusCode == 401 || response.body.startsWith('<')) {
          await handleSessionExpired(context);
          throw Exception('SESSION_EXPIRED');
        }
      }

      if (response.statusCode == 200 && data["success"] == true) {
        return Map<String, dynamic>.from(data);
      }

      return null;
    } catch (e) {
      debugPrint("Get customer account error: $e");
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> fetchCustomerList({
    required BuildContext context,
    required String webUri,
    String? search,
  }) async {
    try {
      final pref = await SharedPreferences.getInstance();
      final token = pref.getString("auth_token");

      if (context.mounted) {
        if (token == null) {
          await handleSessionExpired(context);
          throw Exception('SESSION_EXPIRED');
        }
      }

      final query = search != null && search.isNotEmpty
          ? "?search=$search"
          : "";

      final response = await http.get(
        Uri.parse("$webUri/customers/list$query"),
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
      );

      final data = jsonDecode(response.body);

      if (context.mounted) {
        if (response.statusCode == 401 || response.body.startsWith('<')) {
          await handleSessionExpired(context);
          throw Exception('SESSION_EXPIRED');
        }
      }

      if (response.statusCode == 200 && data["success"] == true) {
        return List<Map<String, dynamic>>.from(data["customers"]);
      }

      return [];
    } catch (e) {
      debugPrint("Fetch customers error: $e");
      return [];
    }
  }

  Future<Map<String, dynamic>?> updateCustomer({
    required BuildContext context,
    required String customerId,
    required CustomerModelApi customer,
    required String webUri,
  }) async {
    try {
      final pref = await SharedPreferences.getInstance();
      final token = pref.getString("auth_token");

      if (context.mounted) {
        if (token == null) {
          await handleSessionExpired(context);
          throw Exception('SESSION_EXPIRED');
        }
      }

      final response = await http.put(
        Uri.parse("$webUri/customers/edit/$customerId"),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token",
        },
        body: jsonEncode(customer.toJson()),
      );

      final data = jsonDecode(response.body);

      if (context.mounted) {
        if (response.statusCode == 401 || response.body.startsWith('<')) {
          await handleSessionExpired(context);
          throw Exception('SESSION_EXPIRED');
        }
      }

      if (response.statusCode == 200 && data["success"] == true) {
        if (context.mounted) {
          showAppSnackBar(
            context,
            "Customer updated successfully",
            backgroundColor: Colors.green,
          );
        }
        return data["customer"];
      }

      if (context.mounted) {
        showAppSnackBar(context, data["message"] ?? "Update failed");
      }

      return null;
    } catch (e) {
      debugPrint("Update customer error: $e");
      return null;
    }
  }

  Future<Map<String, dynamic>?> getCustomerById({
    required BuildContext context,
    required String customerId,
    required String webUri,
  }) async {
    try {
      final pref = await SharedPreferences.getInstance();
      final token = pref.getString("auth_token");

      if (context.mounted) {
        if (token == null) {
          await handleSessionExpired(context);
          throw Exception('SESSION_EXPIRED');
        }
      }

      final response = await http.get(
        Uri.parse("$webUri/customers/get/$customerId"),
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
      );

      if (response.body.startsWith("<!DOCTYPE")) {
        throw Exception("Server returned HTML (wrong API route)");
      }

      if (context.mounted) {
        if (response.statusCode == 401 || response.body.startsWith('<')) {
          await handleSessionExpired(context);
          throw Exception('SESSION_EXPIRED');
        }
      }

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data["success"] == true) {
        return data["customer"];
      }

      return null;
    } catch (e) {
      debugPrint("Get customer error: $e");
      return null;
    }
  }

  Future<PaginatedSalesResponse> fetchCustomerSalesPaginated({
    required BuildContext context,
    required String customerId,
    required String webUri,
    int page = 1,
    int limit = 15,
    String? search,
    String? status,
    String? paymentStatus,
    String? startDate,
    String? endDate,
  }) async {
    try {
      final pref = await SharedPreferences.getInstance();
      final token = pref.getString('auth_token');

      if (context.mounted && token == null) {
        await handleSessionExpired(context);
        throw Exception('SESSION_EXPIRED');
      }

      /// 🔹 Query Params
      final Map<String, String> queryParams = {
        "page": page.toString(),
        "limit": limit.toString(),
      };

      if (search != null && search.isNotEmpty) {
        queryParams["search"] = search;
      }

      if (status != null && status != "All") {
        queryParams["status"] = status;
      }

      if (paymentStatus != null && paymentStatus != "All") {
        queryParams["paymentStatus"] = paymentStatus;
      }

      if (startDate != null) queryParams["startDate"] = startDate;
      if (endDate != null) queryParams["endDate"] = endDate;

      final uri = Uri.parse(
        "$webUri/customers/$customerId/sales",
      ).replace(queryParameters: queryParams);

      final response = await http.get(
        uri,
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token",
        },
      );

      /// 🔥 Session Expired
      if (context.mounted &&
          (response.statusCode == 401 || response.body.startsWith("<"))) {
        await handleSessionExpired(context);
        throw Exception("SESSION_EXPIRED");
      }

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data["success"] == true) {
          final List list = data["data"] ?? [];

          /// 🔥 IMPORTANT: total count from backend
          final int total = data["total"] ?? list.length;

          return PaginatedSalesResponse(
            sales: list.map((e) => SaleModelApi.fromJson(e)).toList(),
            total: total,
          );
        } else {
          debugPrint("❌ API ERROR: ${data["message"]}");
          return PaginatedSalesResponse(sales: [], total: 0);
        }
      } else {
        debugPrint("❌ HTTP ERROR: ${response.statusCode}");
        return PaginatedSalesResponse(sales: [], total: 0);
      }
    } catch (e) {
      debugPrint("❌ Fetch paginated sales error: $e");
      return PaginatedSalesResponse(sales: [], total: 0);
    }
  }

  Future<PaginatedReturnsResponse> fetchCustomerReturnsPaginated({
    required BuildContext context,
    required String customerId,
    required String webUri,
    int page = 1,
    int limit = 15,
    String? search,
    String? startDate,
    String? endDate,
    String? returnType,
  }) async {
    try {
      final pref = await SharedPreferences.getInstance();
      final token = pref.getString('auth_token');

      if (context.mounted && token == null) {
        await handleSessionExpired(context);
        throw Exception('SESSION_EXPIRED');
      }

      /// 🔹 Query Params
      final Map<String, String> queryParams = {
        "page": page.toString(),
        "limit": limit.toString(),
      };

      if (search != null && search.isNotEmpty) {
        queryParams["search"] = search;
      }

      if (startDate != null) queryParams["startDate"] = startDate;
      if (endDate != null) queryParams["endDate"] = endDate;

      if (returnType != null && returnType != "All") {
        queryParams["returnType"] = returnType;
      }

      final uri = Uri.parse(
        "$webUri/customers/$customerId/returns",
      ).replace(queryParameters: queryParams);

      final response = await http.get(
        uri,
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token",
        },
      );

      /// 🔥 Session Expired
      if (context.mounted &&
          (response.statusCode == 401 || response.body.startsWith("<"))) {
        await handleSessionExpired(context);
        throw Exception("SESSION_EXPIRED");
      }

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data["success"] == true) {
          final List list = data["data"] ?? [];

          final int total = data["pagination"]?["total"] ?? list.length;

          final double totalAmount = (data["totalReturnAmount"] ?? 0)
              .toDouble();
          return PaginatedReturnsResponse(
            returns: list.map((e) => SaleReturnModelApi.fromJson(e)).toList(),
            total: total,
            totalAmount: totalAmount,
          );
        } else {
          debugPrint("❌ API ERROR: ${data["message"]}");
          return PaginatedReturnsResponse(
            returns: [],
            total: 0,
            totalAmount: 0,
          );
        }
      } else {
        debugPrint("❌ HTTP ERROR: ${response.statusCode}");
        return PaginatedReturnsResponse(returns: [], total: 0, totalAmount: 0);
      }
    } catch (e) {
      debugPrint("❌ Fetch paginated returns error: $e");
      return PaginatedReturnsResponse(returns: [], total: 0, totalAmount: 0);
    }
  }

  Future<PaginatedCreditsResponse> fetchCustomerCreditsPaginated({
    required BuildContext context,
    required String customerId,
    required String webUri,
    int page = 1,
    int limit = 15,
    String? search,
    String? startDate,
    String? endDate,
    String? status,
  }) async {
    try {
      final pref = await SharedPreferences.getInstance();

      final token = pref.getString('auth_token');

      if (context.mounted && token == null) {
        await handleSessionExpired(context);
        throw Exception('SESSION_EXPIRED');
      }

      /// 🔹 QUERY PARAMS
      final Map<String, String> queryParams = {
        "page": page.toString(),
        "limit": limit.toString(),
      };

      if (search != null && search.isNotEmpty) {
        queryParams["search"] = search;
      }

      if (startDate != null) {
        queryParams["startDate"] = startDate;
      }

      if (endDate != null) {
        queryParams["endDate"] = endDate;
      }

      if (status != null && status != "All") {
        queryParams["status"] = status;
      }

      final uri = Uri.parse(
        "$webUri/customers/$customerId/credits",
      ).replace(queryParameters: queryParams);

      final response = await http.get(
        uri,
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token",
        },
      );

      /// 🔥 SESSION EXPIRED
      if (context.mounted &&
          (response.statusCode == 401 || response.body.startsWith("<"))) {
        await handleSessionExpired(context);

        throw Exception("SESSION_EXPIRED");
      }

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data["success"] == true) {
          final List list = data["data"] ?? [];

          final analytics = data["analytics"] ?? {};

          return PaginatedCreditsResponse(
            credits: List<Map<String, dynamic>>.from(list),

            total: data["pagination"]?["total"] ?? list.length,

            totalCreditAmount: (analytics["totalCreditAmount"] ?? 0).toDouble(),

            totalRemainingAmount: (analytics["totalRemainingAmount"] ?? 0)
                .toDouble(),

            totalUsedAmount: (analytics["totalUsedAmount"] ?? 0).toDouble(),
          );
        } else {
          debugPrint("❌ API ERROR: ${data["message"]}");

          return PaginatedCreditsResponse(
            credits: [],
            total: 0,
            totalCreditAmount: 0,
            totalRemainingAmount: 0,
            totalUsedAmount: 0,
          );
        }
      } else {
        debugPrint("❌ HTTP ERROR: ${response.statusCode}");

        return PaginatedCreditsResponse(
          credits: [],
          total: 0,
          totalCreditAmount: 0,
          totalRemainingAmount: 0,
          totalUsedAmount: 0,
        );
      }
    } catch (e) {
      debugPrint("❌ Fetch paginated credits error: $e");

      return PaginatedCreditsResponse(
        credits: [],
        total: 0,
        totalCreditAmount: 0,
        totalRemainingAmount: 0,
        totalUsedAmount: 0,
      );
    }
  }

  Future<PaginatedPaymentsResponse> fetchCustomerPaymentsPaginated({
    required BuildContext context,
    required String customerId,
    required String webUri,
    int page = 1,
    int limit = 15,
    String? search,
    String? startDate,
    String? endDate,
    String? type,
  }) async {
    try {
      final pref = await SharedPreferences.getInstance();

      final token = pref.getString('auth_token');

      if (context.mounted && token == null) {
        await handleSessionExpired(context);

        throw Exception('SESSION_EXPIRED');
      }

      /// 🔹 QUERY PARAMS
      final Map<String, String> queryParams = {
        "page": page.toString(),
        "limit": limit.toString(),
      };

      if (search != null && search.isNotEmpty) {
        queryParams["search"] = search;
      }

      if (startDate != null) {
        queryParams["startDate"] = startDate;
      }

      if (endDate != null) {
        queryParams["endDate"] = endDate;
      }

      if (type != null && type != "All") {
        queryParams["type"] = type;
      }

      final uri = Uri.parse(
        "$webUri/customers/$customerId/payments",
      ).replace(queryParameters: queryParams);

      final response = await http.get(
        uri,
        headers: {
          "Content-Type": "application/json",

          "Authorization": "Bearer $token",
        },
      );

      /// 🔥 SESSION EXPIRED
      if (context.mounted &&
          (response.statusCode == 401 || response.body.startsWith("<"))) {
        await handleSessionExpired(context);

        throw Exception("SESSION_EXPIRED");
      }

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data["success"] == true) {
          final List list = data["data"] ?? [];

          final analytics = data["analytics"] ?? {};

          return PaginatedPaymentsResponse(
            payments: List<Map<String, dynamic>>.from(list),

            total: data["pagination"]?["total"] ?? list.length,

            totalReceivedAmount: (analytics["totalReceivedAmount"] ?? 0)
                .toDouble(),

            totalRefundedAmount: (analytics["totalRefundedAmount"] ?? 0)
                .toDouble(),

            netSettlementAmount: (analytics["netSettlementAmount"] ?? 0)
                .toDouble(),
          );
        } else {
          debugPrint("❌ API ERROR: ${data["message"]}");

          return PaginatedPaymentsResponse(
            payments: [],
            total: 0,
            totalReceivedAmount: 0,
            totalRefundedAmount: 0,
            netSettlementAmount: 0,
          );
        }
      } else {
        debugPrint("❌ HTTP ERROR: ${response.statusCode}");

        return PaginatedPaymentsResponse(
          payments: [],
          total: 0,
          totalReceivedAmount: 0,
          totalRefundedAmount: 0,
          netSettlementAmount: 0,
        );
      }
    } catch (e) {
      debugPrint("❌ Fetch paginated payments error: $e");

      return PaginatedPaymentsResponse(
        payments: [],
        total: 0,
        totalReceivedAmount: 0,
        totalRefundedAmount: 0,
        netSettlementAmount: 0,
      );
    }
  }
}

class PaginatedSalesResponse {
  final List<SaleModelApi> sales;
  final int total;

  PaginatedSalesResponse({required this.sales, required this.total});
}

class PaginatedReturnsResponse {
  final List<SaleReturnModelApi> returns;
  final int total;
  final double totalAmount;

  PaginatedReturnsResponse({
    required this.returns,
    required this.total,
    required this.totalAmount,
  });
}

class PaginatedCreditsResponse {
  final List<Map<String, dynamic>> credits;

  final int total;

  final double totalCreditAmount;
  final double totalRemainingAmount;
  final double totalUsedAmount;

  PaginatedCreditsResponse({
    required this.credits,
    required this.total,
    required this.totalCreditAmount,
    required this.totalRemainingAmount,
    required this.totalUsedAmount,
  });
}

class PaginatedPaymentsResponse {
  final List<Map<String, dynamic>> payments;

  final int total;

  final double totalReceivedAmount;
  final double totalRefundedAmount;
  final double netSettlementAmount;

  PaginatedPaymentsResponse({
    required this.payments,
    required this.total,
    required this.totalReceivedAmount,
    required this.totalRefundedAmount,
    required this.netSettlementAmount,
  });
}
