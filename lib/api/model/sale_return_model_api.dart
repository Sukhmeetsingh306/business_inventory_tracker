class SaleReturnItemModelApi {
  final String productId;
  final String description;
  final double quantity;
  final String unit;
  final double rate;

  final double cgstRate;
  final double sgstRate;

  final double cgstAmount;
  final double sgstAmount;

  final double baseAmount;
  final double returnAmount;

  SaleReturnItemModelApi({
    required this.productId,
    required this.description,
    required this.quantity,
    required this.unit,
    required this.rate,
    required this.cgstRate,
    required this.sgstRate,
    required this.cgstAmount,
    required this.sgstAmount,
    required this.baseAmount,
    required this.returnAmount,
  });

  factory SaleReturnItemModelApi.fromJson(Map<String, dynamic> json) {
    return SaleReturnItemModelApi(
      productId: json['productId']?.toString() ?? '',
      description: json['description'] ?? '',
      quantity: (json['quantity'] ?? 0).toDouble(),
      unit: json['unit'] ?? '',
      rate: (json['rate'] ?? 0).toDouble(),

      cgstRate: (json['cgstRate'] ?? 0).toDouble(),
      sgstRate: (json['sgstRate'] ?? 0).toDouble(),

      cgstAmount: (json['cgstAmount'] ?? 0).toDouble(),
      sgstAmount: (json['sgstAmount'] ?? 0).toDouble(),

      baseAmount: (json['baseAmount'] ?? 0).toDouble(),
      returnAmount: (json['returnAmount'] ?? 0).toDouble(),
    );
  }
}

class SaleReturnModelApi {
  final String id;
  final String returnInvoiceNo;
  final String originalSale;
  final String originalInvoiceNo;
  final String customerName;
  final double totalReturnAmount;
  final String refundType;
  final String? refundMethod;
  final String refundStatus;
  final double adjustedAgainstDue;
  final double refundAmount;
  final bool storeCreditCreated;
  final String? reason;
  final List<SaleReturnItemModelApi> items;
  final String? businessName;
  final String? businessAddress;
  final String? gstin;

  final String? customerPhone;
  final String? customerEmail;
  final String? customerAddress;
  final String? customerGSTIN;
  final DateTime createdAt;

  SaleReturnModelApi({
    required this.id,
    this.businessName,
    this.businessAddress,
    this.gstin,
    this.customerPhone,
    this.customerEmail,
    this.customerAddress,
    this.customerGSTIN,
    required this.returnInvoiceNo,
    required this.originalSale,
    required this.originalInvoiceNo,
    required this.customerName,
    required this.totalReturnAmount,
    required this.refundType,
    this.refundMethod,
    required this.refundStatus,
    required this.adjustedAgainstDue,
    required this.refundAmount,
    required this.storeCreditCreated,
    required this.items,
    required this.createdAt,
    this.reason,
  });

  factory SaleReturnModelApi.fromJson(Map<String, dynamic> json) {
    final originalSaleData = json['originalSale'];

    String parsedOriginalSale = '';

    if (originalSaleData is Map) {
      parsedOriginalSale = originalSaleData['_id']?.toString() ?? '';
    } else {
      parsedOriginalSale = originalSaleData?.toString() ?? '';
    }

    //  debugPrint("✅ PARSED ORIGINAL SALE: $parsedOriginalSale");

    return SaleReturnModelApi(
      id: json['_id'] ?? '',
      returnInvoiceNo: json['returnInvoiceNo'] ?? '',
      originalSale: parsedOriginalSale,
      originalInvoiceNo: json['originalInvoiceNo'] ?? '',
      customerName: json['customerName'] ?? '',
      businessName: json['businessName'],
      businessAddress: json['businessAddress'],
      gstin: json['gstin'],
      customerPhone: json['customerPhone'],
      customerEmail: json['customerEmail'],
      customerAddress: json['customerAddress'],
      customerGSTIN: json['customerGSTIN'],
      totalReturnAmount: (json['totalReturnAmount'] ?? 0).toDouble(),
      refundType: json['refundType'] ?? 'refund',
      refundMethod: json['refundMethod'],
      refundStatus: json['refundStatus'] ?? 'Processed',
      adjustedAgainstDue: (json['adjustedAgainstDue'] ?? 0).toDouble(),
      storeCreditCreated: json['storeCreditCreated'] ?? false,
      reason: json['reason'],
      refundAmount: (json['refundAmount'] ?? 0).toDouble(),
      createdAt: DateTime.parse(json['createdAt']),
      items: (json['items'] as List? ?? [])
          .map((e) => SaleReturnItemModelApi.fromJson(e))
          .toList(),
    );
  }
}
