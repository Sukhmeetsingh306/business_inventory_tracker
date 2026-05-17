import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:go_router/go_router.dart';

import '../../globals_variables.dart' show webUri;
import '../../screens/session/user_session.dart';
import '../../utils/code/text_code.dart';
import '../model/login_model_api.dart';

class BusinessLoginController {
  /// ---------------- REGISTER ----------------
  Future<void> registerUser({
    required BuildContext context,
    required String email,
    required String password,
    required String companyName,
    required String panNumber,
    required String companyDescription,
    required List<String> companyNumber,
    required String bankName,
    required String bankAccountNumber,
    required String bankBranch,
    required String ifsCode,
    required String companyType,
    required String address,
    String? gstNumber,
    required Map<String, String> addressComponents,
  }) async {
    try {
      final body = {
        'email': email,
        'password': password,
        'companyName': companyName,
        'companyDescription': companyDescription,
        'companyNumber': companyNumber,
        'panNumber': panNumber,
        'bankName': bankName,
        'bankAccountNumber': bankAccountNumber,
        'bankBranch': bankBranch,
        'ifsCode': ifsCode,
        'companyType': companyType,
        'address': address,
        'gstNumber': gstNumber,
        'addressComponents': addressComponents,
      };

      final response = await http.post(
        Uri.parse('$webUri/owner/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 201 && context.mounted) {
        showAppSnackBar(
          context,
          data['message'] ?? 'Account created successfully',
          backgroundColor: Colors.green,
        );
      } else if (context.mounted) {
        showAppSnackBar(context, data['message'] ?? 'Registration failed');
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Registration failed')));
      }
    }
  }

  /// ---------------- LOGIN ----------------
  Future<bool> loginUser({
    required BuildContext context,
    required String email,
    required String password,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$webUri/owner/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('auth_token', data['token']);
        await prefs.setString('user', jsonEncode(data['user']));

        final user = LoginModelApi.fromLogin(data['user']);

        UserSession.instance.value = user;

        fetchUserProfile();

        return true;
      }
      if (context.mounted) {
        showAppSnackBar(context, data['message'] ?? 'Login failed');
      }

      return false;
    } catch (_) {
      return false;
    }
  }

  /// ---------------- FETCH FULL PROFILE ----------------
  Future<bool> fetchUserProfile() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final token = prefs.getString('auth_token');

      if (token == null) return false;

      final response = await http.get(
        Uri.parse('$webUri/owner/profile'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        final user = LoginModelApi.fromLogin(data['user']);

        // ✅ Update session
        UserSession.instance.value = user;

        // ✅ Save full profile
        await prefs.setString('user', jsonEncode(data['user']));

        return true;
      }

      return false;
    } catch (e) {
      debugPrint("FETCH PROFILE ERROR: $e");
      return false;
    }
  }

  /// ---------------- UPDATE PROFILE ----------------
  Future<bool> updateUserProfile({
    required BuildContext context,
    required Map<String, dynamic> updatedFields,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      if (token == null) return false;

      final response = await http.put(
        Uri.parse('$webUri/owner/update-profile'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(updatedFields),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        final user = LoginModelApi.fromLogin(data['user']);
        await prefs.setString('user', jsonEncode(data['user']));
        UserSession.instance.value = user;
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  /// ---------------- LOGOUT ----------------
  Future<void> signOutUser(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    await prefs.remove('user');
    UserSession.instance.value = null;

    if (context.mounted) context.go('/login-user');
  }

  // =========================================================
  // 🔴 BELOW IS THE ONLY NEW CODE (SAFE ADDITION)
  // =========================================================

  /// ---------------- SEND DELETE OTP ----------------
  Future<bool> sendDeleteOtp() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      if (token == null) return false;

      final response = await http.post(
        Uri.parse('$webUri/owner/delete-account/send-otp'),
        headers: {'Authorization': 'Bearer $token'},
      );

      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// ---------------- CONFIRM DELETE ACCOUNT ----------------
  Future<bool> deleteAccountWithOtp({
    required BuildContext context,
    required String otp,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      if (token == null) return false;

      final response = await http.post(
        Uri.parse('$webUri/owner/delete-account/confirm'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'otp': otp}),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        await signOutUser(context);
        return true;
      }

      if (context.mounted) {
        showAppSnackBar(context, data['message'] ?? 'Delete failed');
      }

      return false;
    } catch (e) {
      if (context.mounted) {
        showAppSnackBar(context, 'Error: $e');
      }
      return false;
    }
  }
}
