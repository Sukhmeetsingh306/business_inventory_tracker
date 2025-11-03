import 'dart:convert';

class LoginModelApi {
  final String id;
  final String email;
  final String password;
  final String companyName;
  final String companyDescription;
  final List<String> companyNumber;
  final String panNumber;
  final String bankName;
  final String bankAccountNumber;
  final String bankBranch;
  final String ifsCode;
  final String companyType;
  final String? gstNumber;
  final String? address;
  final String token;
  final List<String> roles;
  final String primaryRole;

  LoginModelApi({
    required this.id,
    required this.email,
    required this.password,
    required this.companyName,
    required this.companyDescription,
    required this.companyNumber,
    required this.panNumber,
    required this.bankName,
    required this.bankAccountNumber,
    required this.bankBranch,
    required this.ifsCode,
    required this.companyType,
    required this.token,
    required this.roles,
    this.address,
    this.gstNumber,
    String? primaryRole,
  }) : primaryRole = primaryRole ?? _determinePrimaryRole(roles);

  static String _determinePrimaryRole(List<String> roles) {
    if (roles.contains("admin")) return "admin";
    if (roles.contains("employer")) return "employer";
    if (roles.contains("employee")) return "employee";
    return "";
  }

  Map<String, dynamic> toLogin() {
    return {
      'id': id,
      'email': email,
      'password': password,
      'companyName': companyName,
      'companyDescription': companyDescription,
      'companyNumber': companyNumber,
      'bankName': bankName,
      'bankAccountNumber': bankAccountNumber,
      'bankBranch': bankBranch,
      'panNumber': panNumber,
      'ifsCode': ifsCode,
      'companyType': companyType,
      'gstNumber': gstNumber,
      'token': token,
      'roles': roles,
      'primaryRole': primaryRole,
    };
  }

  factory LoginModelApi.fromLogin(Map<String, dynamic> json) {
    final rolesList = List<String>.from(json['roles'] ?? ["employer"]);
    return LoginModelApi(
      id: json['id'] ?? '',
      email: json['email'] ?? '',
      password: json['password'] ?? '',
      companyName: json['companyName'] ?? '',
      companyDescription: json['companyDescription'] ?? '',
      companyNumber: json['companyNumber'] != null
          ? List<String>.from(json['companyNumber'])
          : [],
      panNumber: json['panNumber'] ?? '',
      bankName: json['bankName'] ?? '',
      bankAccountNumber: json['bankAccountNumber'] ?? '',
      bankBranch: json['bankBranch'] ?? '',
      address: json['address'],
      ifsCode: json['ifsCode'] ?? '',
      companyType: json['companyType'] ?? '',
      gstNumber: json['gstNumber'],
      token: json['token'] ?? '',
      roles: rolesList,
      primaryRole: json['primaryRole'] ?? '',
    );
  }

  String toJson() => json.encode(toLogin());

  factory LoginModelApi.fromJson(String source) =>
      LoginModelApi.fromLogin(json.decode(source));
}
