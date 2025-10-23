import 'dart:convert';

class ProductModelApi {
  final String id;
  final String name;
  final String description;
  final String type;
  final String code;
  final double price;
  final String? shelfCode;
  final int stock;
  // final String createdBy;
  // final DateTime createdAt;
  // final DateTime updatedAt;

  ProductModelApi({
    required this.id,
    required this.name,
    required this.description,
    required this.type,
    required this.code,
    required this.price,
    this.shelfCode,
    required this.stock,
    // required this.createdBy,
    // required this.createdAt,
    // required this.updatedAt,
  });

  factory ProductModelApi.fromProduct(Map<String, dynamic> json) {
    return ProductModelApi(
      id: json['_id'] ?? '',
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      type: json['type'] ?? '',
      code: json['code'] ?? '',
      price: (json['price'] ?? 0).toDouble(),
      shelfCode: json['shelfCode'],
      stock: json['stock'] ?? 0,
      // createdBy: json['createdBy'] ?? '',
      // createdAt: DateTime.parse(json['createdAt']),
      // updatedAt: DateTime.parse(json['updatedAt']),
    );
  }

  // Map<String, dynamic> toProduct() {
  //   return {
  //     '_id': id,
  //     'name': name,
  //     'description': description,
  //     'type': type,
  //     'code': code,
  //     'price': price,
  //     'shelfCode': shelfCode,
  //     'stock': stock,
  //     // 'createdBy': createdBy,
  //     // 'createdAt': createdAt.toIso8601String(),
  //     // 'updatedAt': updatedAt.toIso8601String(),
  //   };
  // }

  Map<String, dynamic> toProduct() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'type': type,
      'code': code,
      'price': price,
      'stock': stock,
      'shelfCode': shelfCode,
    };
  }

  String toJson() => json.encode(toProduct());

  factory ProductModelApi.fromJson(String source) =>
      ProductModelApi.fromProduct(json.decode(source));
}
