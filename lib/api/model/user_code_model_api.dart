import 'dart:convert';

class UserCodesModelApi {
  final List<String> productTypes;
  final List<String> productCodes;
  final List<String> shelfCodes;

  UserCodesModelApi({
    required this.productTypes,
    required this.productCodes,
    required this.shelfCodes,
  });

  factory UserCodesModelApi.fromCode(Map<String, dynamic> json) {
    return UserCodesModelApi(
      productTypes: List<String>.from(json['productTypes'] ?? []),
      productCodes: List<String>.from(json['productCodes'] ?? []),
      shelfCodes: List<String>.from(json['shelfCodes'] ?? []),
    );
  }

  Map<String, dynamic> toCode() {
    return {
      'productTypes': productTypes,
      'productCodes': productCodes,
      'shelfCodes': shelfCodes,
    };
  }

  String toJson() => json.encode(toCode());

  factory UserCodesModelApi.fromJson(String source) =>
      UserCodesModelApi.fromCode(json.decode(source));
}
