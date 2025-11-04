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

  final String? street;
  final String? city;
  final String? state;
  final String? postalCode;
  final String? country;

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
    this.street,
    this.city,
    this.state,
    this.postalCode,
    this.country,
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
      'addressComponents': {
        'street': street,
        'city': city,
        'state': state,
        'postalCode': postalCode,
        'country': country,
      },
    };
  }

  String getPlaceOfSupply() {
    if (state == null || state!.isEmpty) {
      return 'Punjab (03)'; // Default
    }

    // Map states to codes (you can expand this)
    final Map<String, String> stateCodes = {
      'Punjab': '03',
      'Delhi': '07',
      'Haryana': '06',
      'Uttar Pradesh': '09',
      'Maharashtra': '27',
      'Karnataka': '29',
      'Tamil Nadu': '33',
      // Add more states as needed
    };

    final code = stateCodes[state] ?? '03';
    return '$state ($code)';
  }

  factory LoginModelApi.fromLogin(Map<String, dynamic> json) {
    final rolesList = List<String>.from(json['roles'] ?? ["employer"]);
    final addressComponents =
        json['addressComponents'] as Map<String, dynamic>?;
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
      street: addressComponents?['street'],
      city: addressComponents?['city'],
      state: addressComponents?['state'],
      postalCode: addressComponents?['postalCode'],
      country: addressComponents?['country'] ?? 'India',
    );
  }

  String toJson() => json.encode(toLogin());

  factory LoginModelApi.fromJson(String source) =>
      LoginModelApi.fromLogin(json.decode(source));
}
