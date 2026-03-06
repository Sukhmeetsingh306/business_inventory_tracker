class StoreCredit {
  final String id;
  final double creditAmount;
  final double remainingAmount;
  final String status;
  final String? invoiceNo;
  final String? returnInvoice;

  StoreCredit({
    required this.id,
    required this.creditAmount,
    required this.remainingAmount,
    required this.status,
    this.invoiceNo,
    this.returnInvoice,
  });

  factory StoreCredit.fromJson(Map<String, dynamic> json) {
    return StoreCredit(
      id: json['_id'],
      creditAmount: (json['creditAmount'] ?? 0).toDouble(),
      remainingAmount: (json['remainingAmount'] ?? 0).toDouble(),
      status: json['status'] ?? '',
      invoiceNo: json['originalSale']?['invoiceNo'],
      returnInvoice: json['returnId']?['returnInvoiceNo'],
    );
  }
}
