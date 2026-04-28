import 'customer_model_api.dart';
import 'payment_model_api.dart';
import 'sale_return_model_api.dart';
import 'sales_model_api.dart';
import 'store_credit_model_api.dart';

class CustomerAccountModel {
  final CustomerModelApi customer;
  final double totalDue;
  final double totalCredit;

  final List<SaleModelApi> sales;
  final List<SaleReturnModelApi> returns;
  final List<StoreCredit> credits;
  final List<PaymentModelApi> payments;

  CustomerAccountModel({
    required this.customer,
    required this.totalDue,
    required this.totalCredit,
    required this.sales,
    required this.returns,
    required this.credits,
    required this.payments,
  });

  factory CustomerAccountModel.fromJson(Map<String, dynamic> json) {
    return CustomerAccountModel(
      customer: CustomerModelApi.fromJson(json['customer']),
      totalDue: (json['totalDue'] ?? 0).toDouble(),
      totalCredit: (json['totalCredit'] ?? 0).toDouble(),

      sales: (json['sales'] as List? ?? [])
          .map((e) => SaleModelApi.fromJson(e))
          .toList(),

      returns: (json['returns'] as List? ?? [])
          .map((e) => SaleReturnModelApi.fromJson(e))
          .toList(),

      credits: (json['credits'] as List? ?? [])
          .map((e) => StoreCredit.fromJson(e))
          .toList(),

      payments: (json['payments'] as List? ?? [])
          .map((e) => PaymentModelApi.fromJson(e))
          .toList(),
    );
  }
}
