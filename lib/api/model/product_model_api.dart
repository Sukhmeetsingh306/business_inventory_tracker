// product_model_api.dart
import 'dart:convert';

import 'package:flutter/material.dart';

class ProductModelApi {
  final String id;
  final String name;
  final String description;
  final String type;
  final String code;
  final double price;
  final double cgst;
  final double sgst;
  final double totalGst;
  final double priceWithGst;
  final String companyName;
  final double purchaseCost;
  final String? shelfCode;
  final double stock;
  final String unit;

  // ✅ Add these two
  final DateTime? createdAt;
  final DateTime? updatedAt;

  ProductModelApi({
    required this.companyName,
    required this.purchaseCost,
    required this.id,
    required this.name,
    required this.description,
    required this.type,
    required this.code,
    required this.price,
    this.cgst = 0.0,
    this.sgst = 0.0,
    this.totalGst = 0.0,
    required this.priceWithGst,
    this.shelfCode,
    required this.stock,
    this.unit = 'pieces',
    this.createdAt,
    this.updatedAt,
  });

  factory ProductModelApi.fromProduct(Map<String, dynamic> json) {
    try {
      debugPrint('Parsing product JSON: $json');

      return ProductModelApi(
        id: json['_id'] ?? '',
        name: json['name'] ?? '',
        description: json['description'] ?? '',
        type: json['type'] ?? '',
        code: json['code'] ?? '',
        price: (json['price'] ?? 0).toDouble(),
        cgst: (json['cgst'] ?? 0).toDouble(),
        sgst: (json['sgst'] ?? 0).toDouble(),
        totalGst: (json['totalGst'] ?? 0).toDouble(),
        priceWithGst: (json['priceWithGst'] ?? json['price'] ?? 0).toDouble(),
        shelfCode: json['shelfCode'],
        stock: (json['stock'] ?? 0).toDouble(),
        unit: json['unit'] ?? 'pieces',
        companyName: json['companyName'] ?? '',
        purchaseCost: (json['purchaseCost'] ?? 0).toDouble(),
        createdAt: json['createdAt'] != null
            ? DateTime.parse(json['createdAt'])
            : null,
        updatedAt: json['updatedAt'] != null
            ? DateTime.parse(json['updatedAt'])
            : null,
      );
    } catch (e) {
      debugPrint('❌ Error parsing product: $e');
      debugPrint('JSON was: $json');
      rethrow;
    }
  }

  Map<String, dynamic> toProduct() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'type': type,
      'code': code,
      'price': price,
      'cgst': cgst,
      'sgst': sgst,
      'totalGst': totalGst,
      'priceWithGst': priceWithGst,
      'stock': stock,
      'unit': unit,
      'shelfCode': shelfCode,
      'companyName': companyName,
      'purchaseCost': purchaseCost,
    };
  }

  String toJson() => json.encode(toProduct());

  factory ProductModelApi.fromJson(String source) =>
      ProductModelApi.fromProduct(json.decode(source));

  // In product_model_api.dart - Add this factory constructor

  factory ProductModelApi.fromSaleItem({
    required String productId,
    required String description,
    required String unit,
    required double costRate,
    required double quantity,
    required double cgstRate,
    required double sgstRate,
    String? hsnSacCode,
    String companyName = '',
  }) {
    return ProductModelApi(
      id: productId,
      name: description,
      description: description,
      code: hsnSacCode ?? '',
      type: 'Other',
      unit: unit,
      price: costRate,
      stock: quantity,
      cgst: cgstRate,
      sgst: sgstRate,
      totalGst: cgstRate + sgstRate,
      priceWithGst: costRate * (1 + (cgstRate + sgstRate) / 100),
      companyName: companyName,
      purchaseCost: costRate,
      shelfCode: null,
    );
  }
}
