import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class UserCodesController {
  final String webUri;

  UserCodesController({required this.webUri});

  // Add a new code e.g. productTypes, productCodes, shelfCodes
  Future<bool> addNewCode({
    required BuildContext context,
    required String category,
    required String value,
  }) async {
    try {
      final SharedPreferences pref = await SharedPreferences.getInstance();
      final String? token = pref.getString('auth_token');

      if (token == null) throw Exception('User not authenticated');

      final response = await http.post(
        Uri.parse('$webUri/product/codes/add-code'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'category': category, 'value': value}),
      );

      if (response.statusCode == 201) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('New $category added successfully')),
          );
        }
        return true;
      } else {
        final responseData = jsonDecode(response.body);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                responseData['message'] ?? 'Failed to add new code',
              ),
            ),
          );
        }
        return false;
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error adding new code: $e')));
      }
      return false;
    }
  }

  // Fetch all saved codes for the logged-in user
  Future<Map<String, List<String>>> fetchCodes(BuildContext context) async {
    try {
      final SharedPreferences pref = await SharedPreferences.getInstance();
      final String? token = pref.getString('auth_token');

      if (token == null) throw Exception('User not authenticated');

      final res = await http.get(
        Uri.parse('$webUri/product/codes'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final productTypes = List<String>.from(data['productTypes'] ?? []);
        final productCodes = List<String>.from(data['productCodes'] ?? []);
        final shelfCodes = List<String>.from(data['shelfCodes'] ?? []);
        final companyNames = List<String>.from(data['companyNames'] ?? []);

        return {
          'productTypes': productTypes,
          'productCodes': productCodes,
          'shelfCodes': shelfCodes,
          'companyNames': companyNames,
        };
      } else {
        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Failed to fetch codes')));
        }
        return {
          'productTypes': [],
          'productCodes': [],
          'shelfCodes': [],
          'companyNames': [],
        };
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error fetching codes: $e')));
      }
      return {
        'productTypes': [],
        'productCodes': [],
        'shelfCodes': [],
        'companyNames': [],
      };
    }
  }
}
