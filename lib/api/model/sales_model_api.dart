// api/model/sale_model_api.dart
import 'dart:convert';
//import 'package:flutter/material.dart';

class SaleItemModelApi {
  final int srNo;
  final String description;
  final String? hsnSacCode;
  final String? size;
  final double quantity;
  final String unit;
  final double costRate;
  final double costAmount;
  final double sgstRate;
  final double sgstAmount;
  final double cgstRate;
  final double cgstAmount;
  final double totalGst;
  final double amount;
  final String productId;

  SaleItemModelApi({
    required this.srNo,
    required this.description,
    this.hsnSacCode,
    this.size,
    required this.quantity,
    required this.unit,
    required this.costRate,
    required this.costAmount,
    required this.sgstRate,
    required this.sgstAmount,
    required this.cgstRate,
    required this.cgstAmount,
    required this.totalGst,
    required this.amount,
    required this.productId,
  });

  factory SaleItemModelApi.fromJson(Map<String, dynamic> json) {
    return SaleItemModelApi(
      srNo: json['srNo'] ?? 0,
      description: json['description'] ?? '',
      hsnSacCode: json['hsnSacCode'],
      size: json['size'],
      quantity: (json['quantity'] ?? 0).toDouble(),
      unit: json['unit'] ?? 'pieces',
      costRate: (json['costRate'] ?? 0).toDouble(),
      costAmount: (json['costAmount'] ?? 0).toDouble(),
      sgstRate: (json['sgstRate'] ?? 0).toDouble(),
      sgstAmount: (json['sgstAmount'] ?? 0).toDouble(),
      cgstRate: (json['cgstRate'] ?? 0).toDouble(),
      cgstAmount: (json['cgstAmount'] ?? 0).toDouble(),
      totalGst: (json['totalGst'] ?? 0).toDouble(),
      amount: (json['amount'] ?? 0).toDouble(),
      productId: json['productId'] is Map
          ? json['productId']['_id'] ?? ''
          : json['productId'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'srNo': srNo,
      'description': description,
      'hsnSacCode': hsnSacCode,
      'size': size,
      'quantity': quantity,
      'unit': unit,
      'costRate': costRate,
      'costAmount': costAmount,
      'sgstRate': sgstRate,
      'sgstAmount': sgstAmount,
      'cgstRate': cgstRate,
      'cgstAmount': cgstAmount,
      'totalGst': totalGst,
      'amount': amount,
      'productId': productId,
    };
  }
}

class SaleModelApi {
  final String? id;
  final String? invoiceNo;
  final DateTime? invoiceDate;
  final String businessName;
  final String? businessAddress;
  final String? businessState;
  final String? businessDescription;
  final String? gstin;
  final String billedTo;
  final String? customerName;
  final String? customerPhone;
  final String? customerEmail;
  final String? customerGSTIN;
  final String? customerAddress;
  final String? shippedTo;
  final String? shippingAddress;
  final String? partyPAN;
  final String? partyMobileNo;
  final String? placeOfSupply;
  final String reverseCharge;
  final List<SaleItemModelApi> items;
  final double subtotal;
  final double totalCGST;
  final double totalSGST;
  final double totalGST;
  final double grandTotal;
  final double totalQuantity;
  final String amountInWords;
  final Map<String, dynamic>? bankDetails;
  final List<String>? termsAndConditions;
  final String paymentStatus;
  final double paidAmount;
  final double dueAmount;
  final String? paymentMethod;
  final DateTime? paymentDate;
  final String? authorizedSignatory;
  final String status;
  final String? notes;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  SaleModelApi({
    this.id,
    this.invoiceNo,
    this.invoiceDate,
    required this.businessName,
    this.businessAddress,
    this.businessState,
    this.businessDescription,
    this.gstin,
    required this.billedTo,
    this.customerName,
    this.customerPhone,
    this.customerEmail,
    this.customerGSTIN,
    this.customerAddress,
    this.shippedTo,
    this.shippingAddress,
    this.partyPAN,
    this.partyMobileNo,
    this.placeOfSupply,
    this.reverseCharge = 'N',
    required this.items,
    required this.subtotal,
    required this.totalCGST,
    required this.totalSGST,
    required this.totalGST,
    required this.grandTotal,
    required this.totalQuantity,
    required this.amountInWords,
    this.bankDetails,
    this.termsAndConditions,
    this.paymentStatus = 'Unpaid',
    this.paidAmount = 0.0,
    this.dueAmount = 0.0,
    this.paymentMethod,
    this.paymentDate,
    this.authorizedSignatory,
    this.status = 'Confirmed',
    this.notes,
    this.createdAt,
    this.updatedAt,
  });

  factory SaleModelApi.fromJson(Map<String, dynamic> json) {
    try {
      // debugPrint('Parsing sale JSON: ${json['invoiceNo']}');

      return SaleModelApi(
        id: json['_id'],
        invoiceNo: json['invoiceNo'],
        invoiceDate: json['invoiceDate'] != null
            ? DateTime.parse(json['invoiceDate'])
            : null,
        businessName: json['businessName'] ?? '',
        businessAddress: json['businessAddress'],
        businessState: json['businessState'],
        businessDescription: json['businessDescription'],
        gstin: json['gstin'],
        billedTo: json['billedTo'] ?? '',
        customerName: json['customerName'],
        customerPhone: json['customerPhone'],
        customerEmail: json['customerEmail'],
        customerGSTIN: json['customerGSTIN'],
        customerAddress: json['customerAddress'],
        shippedTo: json['shippedTo'],
        shippingAddress: json['shippingAddress'],
        partyPAN: json['partyPAN'],
        partyMobileNo: json['partyMobileNo'],
        placeOfSupply: json['placeOfSupply'],
        reverseCharge: json['reverseCharge'] ?? 'N',
        items:
            (json['items'] as List?)
                ?.map((item) => SaleItemModelApi.fromJson(item))
                .toList() ??
            [],
        subtotal: (json['subtotal'] ?? 0).toDouble(),
        totalCGST: (json['totalCGST'] ?? 0).toDouble(),
        totalSGST: (json['totalSGST'] ?? 0).toDouble(),
        totalGST: (json['totalGST'] ?? 0).toDouble(),
        grandTotal: (json['grandTotal'] ?? 0).toDouble(),
        totalQuantity: (json['totalQuantity'] ?? 0).toDouble(),
        amountInWords: json['amountInWords'] ?? '',
        bankDetails: json['bankDetails'],
        termsAndConditions: (json['termsAndConditions'] as List?)
            ?.map((e) => e.toString())
            .toList(),
        paymentStatus: json['paymentStatus'] ?? 'Paid',
        paidAmount: (json['paidAmount'] ?? 0).toDouble(),
        dueAmount: (json['dueAmount'] ?? 0).toDouble(),
        paymentMethod: json['paymentMethod'] ?? 'Cash',
        paymentDate: json['paymentDate'] != null
            ? DateTime.parse(json['paymentDate'])
            : null,
        authorizedSignatory: json['authorizedSignatory'],
        status: json['status'] ?? 'Confirmed',
        notes: json['notes'],
        createdAt: json['createdAt'] != null
            ? DateTime.parse(json['createdAt'])
            : null,
        updatedAt: json['updatedAt'] != null
            ? DateTime.parse(json['updatedAt'])
            : null,
      );
    } catch (e) {
      // debugPrint('❌ Error parsing sale: $e');
      // debugPrint('JSON was: $json');
      rethrow;
    }
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) '_id': id,
      if (invoiceNo != null) 'invoiceNo': invoiceNo,
      if (invoiceDate != null) 'invoiceDate': invoiceDate!.toIso8601String(),
      'businessName': businessName,
      'businessAddress': businessAddress,
      'businessDescription': businessDescription,
      'gstin': gstin,
      'billedTo': billedTo,
      'customerName': customerName,
      'customerPhone': customerPhone,
      'customerEmail': customerEmail,
      'customerGSTIN': customerGSTIN,
      'customerAddress': customerAddress,
      'shippedTo': shippedTo,
      'shippingAddress': shippingAddress,
      'partyPAN': partyPAN,
      'partyMobileNo': partyMobileNo,
      'placeOfSupply': placeOfSupply,
      'reverseCharge': reverseCharge,
      'items': items.map((item) => item.toJson()).toList(),
      'subtotal': subtotal,
      'totalCGST': totalCGST,
      'totalSGST': totalSGST,
      'totalGST': totalGST,
      'grandTotal': grandTotal,
      'totalQuantity': totalQuantity,
      'amountInWords': amountInWords,
      if (bankDetails != null) 'bankDetails': bankDetails,
      if (termsAndConditions != null) 'termsAndConditions': termsAndConditions,
      'paymentStatus': paymentStatus,
      'paidAmount': paidAmount,
      'dueAmount': dueAmount,
      'paymentMethod': paymentMethod,
      if (paymentDate != null) 'paymentDate': paymentDate!.toIso8601String(),
      'authorizedSignatory': authorizedSignatory,
      'status': status,
      'notes': notes,
    };
  }

  String toJsonString() => json.encode(toJson());

  factory SaleModelApi.fromJsonString(String source) =>
      SaleModelApi.fromJson(json.decode(source));
}
