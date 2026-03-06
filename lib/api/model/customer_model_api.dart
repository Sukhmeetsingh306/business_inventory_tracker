import 'dart:convert';

class CustomerModelApi {
  final String id;
  final String name;
  final String phone;
  final String? email;
  final String? address;
  final String? gstIn;
  final String? notes;

  CustomerModelApi({
    required this.id,
    required this.name,
    required this.phone,
    this.email,
    this.address,
    this.gstIn,
    this.notes,
  });

  /// JSON → Model
  factory CustomerModelApi.fromJson(Map<String, dynamic> json) {
    return CustomerModelApi(
      id: json['_id'] ?? '',
      name: json['name'] ?? '',
      phone: json['phone'] ?? '',
      email: json['email'],
      address: json['address'],
      gstIn: json['gstIn'],
      notes: json['notes'],
    );
  }

  /// Model → JSON
  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'name': name,
      'phone': phone,
      if (email != null) 'email': email,
      if (address != null) 'address': address,
      if (gstIn != null) 'gstIn': gstIn,
      if (notes != null) 'notes': notes,
    };
  }

  /// API String → Model
  factory CustomerModelApi.fromJsonString(String source) {
    return CustomerModelApi.fromJson(json.decode(source));
  }

  /// Customer List API → Model
  factory CustomerModelApi.fromCustomerListItem(Map<String, dynamic> item) {
    return CustomerModelApi(
      id: item['_id'] ?? '',
      name: item['name'] ?? '',
      phone: item['phone'] ?? '',
      email: item['email'],
      address: item['address'],
      gstIn: item['gstIn'],
      notes: item['notes'],
    );
  }
}
