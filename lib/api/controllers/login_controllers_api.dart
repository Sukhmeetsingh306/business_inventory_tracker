import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:go_router/go_router.dart';

import '../../globals_variables.dart' show webUri;
import '../model/login_model_api.dart';

class BusinessLoginController {
  // Register new user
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
      // Prepare the request body - matching backend expectations
      final Map<String, dynamic> requestBody = {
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
        'gstNumber': gstNumber ?? '',
        'addressComponents': addressComponents,
      };

      // Debug: Print the request body
      // print('=== Sending Registration Request ===');
      // print('URL: $webUri/owner/register');
      // print('Body: ${jsonEncode(requestBody)}');
      // print('===================================');

      final response = await http
          .post(
            Uri.parse('$webUri/owner/register'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(requestBody),
          )
          .timeout(
            const Duration(seconds: 15),
            onTimeout: () {
              throw Exception('Request timed out');
            },
          );

      // // Debug: Print response
      // print('=== Registration Response ===');
      // print('Status Code: ${response.statusCode}');
      // print('Response Body: ${response.body}');
      // print('============================');

      final responseData = jsonDecode(response.body);

      if (response.statusCode == 201) {
        // Show success message
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                responseData['message'] ?? "Account successfully created!",
              ),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 3),
            ),
          );
        }
      } else {
        // Handle error responses
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(responseData['message'] ?? 'Registration failed'),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 3),
            ),
          );
        }
      }
    } on http.ClientException catch (e) {
      debugPrint('Registration HTTP error: ${e.toString()}');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Network error. Please check your connection.'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      //  debugPrint('Registration error: ${e.toString()}');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Registration failed: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 3),
          ),
        );
      }
    }
  }

  // Login user
  Future<bool> loginUser({
    required BuildContext context,
    required String email,
    required String password,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$webUri/owner/login'),
            body: jsonEncode({'email': email, 'password': password}),
            headers: {'Content-Type': 'application/json'},
          )
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () {
              throw Exception('Request timed out');
            },
          );

      final responseData = jsonDecode(response.body);

      final String token = responseData['token'] ?? '';
      final Map<String, dynamic> userMap = responseData['user'] ?? {};

      if (response.statusCode == 200) {
        if (token.isEmpty || userMap.isEmpty) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Login failed due to missing data')),
            );
          }
          return false;
        }

        final user = LoginModelApi.fromLogin(userMap);

        if (!(user.roles.contains("employer") ||
            user.roles.contains("admin"))) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('You do not have access to login.')),
            );
          }
          return false;
        }

        // Store token and user data in SharedPreferences securely
        final SharedPreferences pref = await SharedPreferences.getInstance();
        await pref.setString('auth_token', token);
        await pref.setString('user', jsonEncode(userMap));

        // Debug: validate store operation
        //  final storedToken = pref.getString('auth_token');
        //  debugPrint('Stored token after login: $storedToken');

        if (context.mounted) context.go('/homePage');

        return true;
      } else {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(responseData['message'] ?? 'Login failed')),
          );
        }
        return false;
      }
    } catch (e) {
      // debugPrint('Login error: ${e.toString()}');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Invalid email or password."),
            duration: Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return false;
    }
  }

  // Update User Profile
  Future<bool> updateUserProfile({
    required BuildContext context,
    required Map<String, dynamic> updatedFields,
  }) async {
    try {
      final pref = await SharedPreferences.getInstance();
      final token = pref.getString("auth_token");

      if (token == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Not authenticated. Please login again."),
          ),
        );
        return false;
      }

      final response = await http.put(
        Uri.parse("$webUri/owner/update-profile"),
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
        body: jsonEncode(updatedFields),
      );

      final responseData = jsonDecode(response.body);

      if (response.statusCode == 200) {
        // Update local stored user info
        await pref.setString("user", jsonEncode(responseData["user"]));

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Profile updated successfully"),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );
        }
        return true;
      } else {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(responseData["message"] ?? "Update failed"),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 3),
            ),
          );
        }
        return false;
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Update failed: ${e.toString()}"),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
      return false;
    }
  }

  Future<void> signOutUser(BuildContext context) async {
    try {
      final SharedPreferences pref = await SharedPreferences.getInstance();
      await pref.remove('auth_token');
      await pref.remove('user');
      if (context.mounted) {
        context.go('/login-user');
      }
    } catch (e) {
      debugPrint('Sign out error: ${e.toString()}');
    }
  }
}
