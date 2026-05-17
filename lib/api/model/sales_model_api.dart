// api/model/sale_model_api.dart
import 'dart:convert';
import 'package:flutter/material.dart';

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
  final double returnedQuantity;
  final double storeCreditUsed;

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
    required this.returnedQuantity,
    required this.productId,
    this.storeCreditUsed = 0.0,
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
      returnedQuantity: (json['returnedQuantity'] ?? 0).toDouble(),
      productId: json['productId'] is Map
          ? json['productId']['_id'] ?? ''
          : json['productId'] ?? '',
      storeCreditUsed: (json['storeCreditUsed'] ?? 0).toDouble(),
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
      'returnedQuantity': returnedQuantity,
      'productId': productId,
      'storeCreditUsed': storeCreditUsed,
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
  final String? customerId;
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
  final bool isPartiallyReturned;
  final double totalReturnedAmount;
  final String? cancelledBy;
  final String? cancelReason;
  final DateTime? cancelledAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final double storeCreditUsed;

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
    this.customerId,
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
    this.isPartiallyReturned = false,
    this.totalReturnedAmount = 0.0,
    this.cancelledAt,
    this.cancelledBy,
    this.cancelReason,
    this.createdAt,
    this.updatedAt,
    this.storeCreditUsed = 0.0,
  });

  factory SaleModelApi.fromJson(Map<String, dynamic> json) {
    try {
      //debugPrint('Parsing sale JSON: ${json['invoiceNo']}');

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
        customerId: json['customerId'] is Map
            ? json['customerId']['_id'] ?? null
            : json['customerId'],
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
        cancelledAt: json['cancelledAt'] != null
            ? DateTime.parse(json['cancelledAt'])
            : null,
        isPartiallyReturned: json['isPartiallyReturned'] ?? false,
        totalReturnedAmount: (json['totalReturnedAmount'] ?? 0).toDouble(),
        cancelledBy: json['cancelledBy'] ?? '',
        cancelReason: json['cancelReason'] ?? '',
        createdAt: json['createdAt'] != null
            ? DateTime.parse(json['createdAt'])
            : null,
        updatedAt: json['updatedAt'] != null
            ? DateTime.parse(json['updatedAt'])
            : null,
        storeCreditUsed: (json['storeCreditUsed'] ?? 0).toDouble(),
      );
    } catch (e) {
      debugPrint('❌ Error parsing sale: $e');
      debugPrint('JSON was: $json');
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
      'customerId': customerId,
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
      'isPartiallyReturned': isPartiallyReturned,
      'totalReturnedAmount': totalReturnedAmount,
      'cancelledAt': cancelledAt,
      'cancelReason': cancelReason,
      'cancelledBy': cancelledBy,
    };
  }

  SaleModelApi copyWith({
    String? id,
    String? invoiceNo,
    DateTime? invoiceDate,

    String? businessName,
    String? businessAddress,
    String? businessState,
    String? businessDescription,
    String? gstin,

    String? billedTo,
    String? customerId,
    String? customerName,
    String? customerPhone,
    String? customerEmail,
    String? customerGSTIN,
    String? customerAddress,

    String? shippedTo,
    String? shippingAddress,

    String? partyPAN,
    String? partyMobileNo,
    String? placeOfSupply,

    String? reverseCharge,

    List<SaleItemModelApi>? items,

    double? subtotal,
    double? totalCGST,
    double? totalSGST,
    double? totalGST,
    double? grandTotal,
    double? totalQuantity,
    double? storeCreditUsed,

    String? amountInWords,

    Map<String, dynamic>? bankDetails,
    List<String>? termsAndConditions,

    String? paymentStatus,
    double? paidAmount,
    double? dueAmount,
    String? paymentMethod,
    DateTime? paymentDate,

    String? authorizedSignatory,

    String? status,
    String? notes,
    bool? isPartiallyReturned,
    double? totalReturnedAmount,
    String? cancelReason,
    String? cancelledBy,
    DateTime? cancelledAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return SaleModelApi(
      id: id ?? this.id,
      invoiceNo: invoiceNo ?? this.invoiceNo,
      invoiceDate: invoiceDate ?? this.invoiceDate,

      businessName: businessName ?? this.businessName,
      businessAddress: businessAddress ?? this.businessAddress,
      businessState: businessState ?? this.businessState,
      businessDescription: businessDescription ?? this.businessDescription,
      gstin: gstin ?? this.gstin,

      billedTo: billedTo ?? this.billedTo,
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      customerEmail: customerEmail ?? this.customerEmail,
      customerGSTIN: customerGSTIN ?? this.customerGSTIN,
      customerAddress: customerAddress ?? this.customerAddress,

      shippedTo: shippedTo ?? this.shippedTo,
      shippingAddress: shippingAddress ?? this.shippingAddress,

      partyPAN: partyPAN ?? this.partyPAN,
      partyMobileNo: partyMobileNo ?? this.partyMobileNo,
      placeOfSupply: placeOfSupply ?? this.placeOfSupply,

      reverseCharge: reverseCharge ?? this.reverseCharge,

      items: items ?? this.items,

      subtotal: subtotal ?? this.subtotal,
      totalCGST: totalCGST ?? this.totalCGST,
      totalSGST: totalSGST ?? this.totalSGST,
      totalGST: totalGST ?? this.totalGST,
      grandTotal: grandTotal ?? this.grandTotal,
      totalQuantity: totalQuantity ?? this.totalQuantity,
      storeCreditUsed: storeCreditUsed ?? this.storeCreditUsed,

      amountInWords: amountInWords ?? this.amountInWords,

      bankDetails: bankDetails ?? this.bankDetails,
      termsAndConditions: termsAndConditions ?? this.termsAndConditions,

      paymentStatus: paymentStatus ?? this.paymentStatus,
      paidAmount: paidAmount ?? this.paidAmount,
      dueAmount: dueAmount ?? this.dueAmount,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paymentDate: paymentDate ?? this.paymentDate,

      authorizedSignatory: authorizedSignatory ?? this.authorizedSignatory,

      status: status ?? this.status,
      notes: notes ?? this.notes,
      isPartiallyReturned: isPartiallyReturned ?? this.isPartiallyReturned,
      totalReturnedAmount: totalReturnedAmount ?? this.totalReturnedAmount,
      cancelReason: cancelReason ?? this.cancelReason,
      cancelledBy: cancelledBy ?? this.cancelledBy,
      cancelledAt: cancelledAt ?? this.cancelledAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // 🔹 Computed Financial Getters

  double get netSaleAmount => grandTotal - totalReturnedAmount;
  bool get isFullyReturned => status == "Returned";
  double get totalReturnedQuantity {
    return items.fold(0.0, (sum, item) => sum + item.returnedQuantity);
  }

  String toJsonString() => json.encode(toJson());

  factory SaleModelApi.fromJsonString(String source) =>
      SaleModelApi.fromJson(json.decode(source));
}
