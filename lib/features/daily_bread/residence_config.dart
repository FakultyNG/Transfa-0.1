import 'package:flutter/material.dart';

enum ResidenceState { add, my }

@immutable
class ResidenceConfig {
  final ResidenceState state;

  /// Header title, e.g. "Add Residence" / "My Residence"
  final String headerTitle;

  /// Header subtitle, e.g. "Where do you live?" / "Home sweet home."
  final String headerSubtitle;

  //  My-Residence read-only data
  final String address;
  final String postalCode;
  final String city;
  final String stateName;
  final String landmark;
  final String country;

  const ResidenceConfig({
    required this.state,
    required this.headerTitle,
    required this.headerSubtitle,
    this.address = '',
    this.postalCode = '',
    this.city = '',
    this.stateName = '',
    this.landmark = '',
    this.country = 'Nigeria',
  });

  // Presets

  /// Add Residence — input + suggestions state
  factory ResidenceConfig.add() => const ResidenceConfig(
    state: ResidenceState.add,
    headerTitle: 'Add Residence',
    headerSubtitle: 'Where do you live?',
  );

  /// My Residence — read-only details state
  factory ResidenceConfig.my({
    required String address,
    required String postalCode,
    required String city,
    required String stateName,
    required String landmark,
    String country = 'Nigeria',
  }) => ResidenceConfig(
    state: ResidenceState.my,
    headerTitle: 'My Residence',
    headerSubtitle: 'Home sweet home.',
    address: address,
    postalCode: postalCode,
    city: city,
    stateName: stateName,
    landmark: landmark,
    country: country,
  );

  /// Convenience: is the user's address populated?
  bool get hasAddress => address.trim().isNotEmpty;

  /// Copy with — used to build the `my` config from `add` inputs.
  ResidenceConfig copyWith({
    ResidenceState? state,
    String? headerTitle,
    String? headerSubtitle,
    String? address,
    String? postalCode,
    String? city,
    String? stateName,
    String? landmark,
    String? country,
  }) {
    return ResidenceConfig(
      state: state ?? this.state,
      headerTitle: headerTitle ?? this.headerTitle,
      headerSubtitle: headerSubtitle ?? this.headerSubtitle,
      address: address ?? this.address,
      postalCode: postalCode ?? this.postalCode,
      city: city ?? this.city,
      stateName: stateName ?? this.stateName,
      landmark: landmark ?? this.landmark,
      country: country ?? this.country,
    );
  }
}
