class CustomerModelApi {
  final String id;
  final String name;
  final String phone;
  final String? email;
  final String? address;
  final String? gstNumber;
  final String? panNumber;
  final Map<String, dynamic>? addressComponents;
  final String? notes;

  CustomerModelApi({
    required this.id,
    required this.name,
    required this.phone,
    this.email,
    this.address,
    this.gstNumber,
    this.panNumber,
    this.addressComponents,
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
      gstNumber: json['gstNumber'],
      panNumber: json['panNumber'],
      addressComponents: json['addressComponents'],
      notes: json['notes'],
    );
  }

  /// Model → JSON
  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'phone': phone,
      if (email != null) 'email': email,
      if (address != null) 'address': address,
      if (gstNumber != null) 'gstNumber': gstNumber,
      if (panNumber != null) 'panNumber': panNumber,
      if (addressComponents != null) 'addressComponents': addressComponents,
      if (notes != null) 'notes': notes,
    };
  }
}
