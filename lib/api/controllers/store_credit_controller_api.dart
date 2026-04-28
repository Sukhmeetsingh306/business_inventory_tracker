import 'dart:convert';
import 'package:http/http.dart' as http;

import '../../globals_variables.dart';

class StoreCreditService {
  static Future<Map<String, dynamic>> getStoreCredit(
    String saleId,
    String token,
  ) async {
    final response = await http.get(
      Uri.parse("$webUri/sales/$saleId/store-credit"),
      headers: {
        "Authorization": "Bearer $token",
        "Content-Type": "application/json",
      },
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception("Failed to load store credit");
    }
  }
}
