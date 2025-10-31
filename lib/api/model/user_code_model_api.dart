import 'dart:convert';

class UserCodesModelApi {
  final List<String> productTypes;
  final List<String> productCodes;
  final List<String> shelfCodes;
  final List<String> companyNames;

  UserCodesModelApi({
    required this.productTypes,
    required this.productCodes,
    required this.shelfCodes,
    required this.companyNames,
  });

  factory UserCodesModelApi.fromCode(Map<String, dynamic> json) {
    return UserCodesModelApi(
      productTypes: List<String>.from(json['productTypes'] ?? []),
      productCodes: List<String>.from(json['productCodes'] ?? []),
      shelfCodes: List<String>.from(json['shelfCodes'] ?? []),
      companyNames: List<String>.from(json['companyNames'] ?? []),
    );
  }

  Map<String, dynamic> toCode() {
    return {
      'productTypes': productTypes,
      'productCodes': productCodes,
      'shelfCodes': shelfCodes,
      'companyNames': companyNames,
    };
  }

  String toJson() => json.encode(toCode());

  factory UserCodesModelApi.fromJson(String source) =>
      UserCodesModelApi.fromCode(json.decode(source));
}
