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
      return ' ';
    }

    final Map<String, String> stateCodes = {
      "Jammu and Kashmir": "01",
      "Himachal Pradesh": "02",
      "Punjab": "03",
      "Chandigarh": "04",
      "Uttarakhand": "05",
      "Haryana": "06",
      "Delhi": "07",
      "Rajasthan": "08",
      "Uttar Pradesh": "09",
      "Bihar": "10",
      "Sikkim": "11",
      "Arunachal Pradesh": "12",
      "Nagaland": "13",
      "Manipur": "14",
      "Mizoram": "15",
      "Tripura": "16",
      "Meghalaya": "17",
      "Assam": "18",
      "West Bengal": "19",
      "Jharkhand": "20",
      "Odisha": "21",
      "Chhattisgarh": "22",
      "Madhya Pradesh": "23",
      "Gujarat": "24",
      "Daman and Diu": "25",
      "Dadra and Nagar Haveli": "26",
      "Maharashtra": "27",
      "Andhra Pradesh (Before Division)": "28",
      "Karnataka": "29",
      "Goa": "30",
      "Lakshadweep": "31",
      "Kerala": "32",
      "Tamil Nadu": "33",
      "Puducherry": "34",
      "Andaman and Nicobar Islands": "35",
      "Telangana": "36",
      "Andhra Pradesh (New)": "37",
      "Ladakh": "38",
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
