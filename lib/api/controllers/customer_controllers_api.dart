import 'dart:convert';
import 'package:http/http.dart' as http;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../utils/code/text_code.dart';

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

      if (token == null) throw Exception("User not authenticated");

      final response = await http.post(
        Uri.parse("$webUri/customers/get-or-create"),
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
        body: jsonEncode({"name": name, "phone": phone}),
      );

      final data = jsonDecode(response.body);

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
    required String name,
    required String phone,
    required String webUri,
  }) async {
    try {
      final pref = await SharedPreferences.getInstance();
      final token = pref.getString("auth_token");

      if (token == null) throw Exception("User not authenticated");

      final response = await http.post(
        Uri.parse("$webUri/customers"),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token",
        },
        body: jsonEncode({"name": name, "phone": phone}),
      );

      final data = jsonDecode(response.body);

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

      if (context.mounted) {
        showAppSnackBar(context, "Error creating customer");
      }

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

      if (token == null) throw Exception("User not authenticated");

      final response = await http.get(
        Uri.parse("$webUri/customers/$customerId/account"),
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
      );

      final data = jsonDecode(response.body);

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

      if (token == null) throw Exception("User not authenticated");

      final query = search != null && search.isNotEmpty
          ? "?search=$search"
          : "";

      final response = await http.get(
        Uri.parse("$webUri/customers/list/$query"),
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data["success"] == true) {
        return List<Map<String, dynamic>>.from(data["customers"]);
      }

      return [];
    } catch (e) {
      debugPrint("Fetch customers error: $e");
      return [];
    }
  }
}
