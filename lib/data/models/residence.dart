class Residence {
  const Residence({
    required this.addressLine,
    required this.postalCode,
    required this.city,
    required this.state,
    required this.landmark,
    required this.country,
  });

  factory Residence.fromJson(Map<String, dynamic> json) => Residence(
    addressLine: (json['addressLine'] ?? '').toString(),
    postalCode: (json['postalCode'] ?? '').toString(),
    city: (json['city'] ?? '').toString(),
    state: (json['state'] ?? '').toString(),
    landmark: (json['landmark'] ?? '').toString(),
    country: (json['country'] ?? 'Nigeria').toString(),
  );

  final String addressLine;
  final String postalCode;
  final String city;
  final String state;
  final String landmark;
  final String country;

  Map<String, dynamic> toJson() => {
    'addressLine': addressLine,
    'postalCode': postalCode,
    'city': city,
    'state': state,
    'landmark': landmark,
    'country': country,
  };

  Residence copyWith({
    String? addressLine,
    String? postalCode,
    String? city,
    String? state,
    String? landmark,
    String? country,
  }) => Residence(
    addressLine: addressLine ?? this.addressLine,
    postalCode: postalCode ?? this.postalCode,
    city: city ?? this.city,
    state: state ?? this.state,
    landmark: landmark ?? this.landmark,
    country: country ?? this.country,
  );
}
