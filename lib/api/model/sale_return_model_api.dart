class SaleReturnItemModelApi {
  final String productId;
  final String description;
  final double quantity;
  final String unit;
  final double rate;
  final double returnAmount;

  SaleReturnItemModelApi({
    required this.productId,
    required this.description,
    required this.quantity,
    required this.unit,
    required this.rate,
    required this.returnAmount,
  });

  factory SaleReturnItemModelApi.fromJson(Map<String, dynamic> json) {
    return SaleReturnItemModelApi(
      productId: json['productId']?.toString() ?? '',
      description: json['description'] ?? '',
      quantity: (json['quantity'] ?? 0).toDouble(),
      unit: json['unit'] ?? '',
      rate: (json['rate'] ?? 0).toDouble(),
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
  final DateTime createdAt;

  SaleReturnModelApi({
    required this.id,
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
    return SaleReturnModelApi(
      id: json['_id'] ?? '',
      returnInvoiceNo: json['returnInvoiceNo'] ?? '',
      originalSale: json['originalSale']?.toString() ?? '',
      originalInvoiceNo: json['originalInvoiceNo'] ?? '',
      customerName: json['customerName'] ?? '',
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
