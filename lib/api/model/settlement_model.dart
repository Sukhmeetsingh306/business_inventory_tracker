class SettlementModel {
  final String customerName;
  final String customerPhone;
  final String? email;
  final double amount;
  final double remaining;
  final String paymentMethod;
  final String type; // Receive / Pay
  final DateTime date;

  SettlementModel({
    required this.customerName,
    required this.customerPhone,
    this.email,
    required this.amount,
    required this.remaining,
    required this.paymentMethod,
    required this.type,
    required this.date,
  });
}
