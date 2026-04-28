class PaymentModelApi {
  final String id;
  final String? customerId;
  final String customerName;
  final String customerPhone;
  final double totalAmount;
  final String transactionType;
  final String paymentMethod;
  final String? referenceType;
  final String? referenceId;
  final DateTime createdAt;

  PaymentModelApi({
    required this.id,
    this.customerId,
    required this.customerName,
    required this.customerPhone,
    required this.totalAmount,
    required this.transactionType,
    required this.paymentMethod,
    this.referenceType,
    this.referenceId,
    required this.createdAt,
  });

  factory PaymentModelApi.fromJson(Map<String, dynamic> json) {
    return PaymentModelApi(
      id: json['_id'] ?? '',
      customerId: json['customerId']?.toString(),
      customerName: json['customerName'] ?? '',
      customerPhone: json['customerPhone'] ?? '',
      totalAmount: (json['totalAmount'] ?? 0).toDouble(),
      transactionType: json['transactionType'] ?? 'payment',
      paymentMethod: json['paymentMethod'] ?? '',
      referenceType: json['referenceType'],
      referenceId: json['referenceId']?.toString(),
      createdAt: DateTime.parse(json['createdAt']),
    );
  }
}
