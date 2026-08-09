import 'package:equatable/equatable.dart';

/// Holds the sign-up wizard's dropdown selections (suffix, sex, and the
/// cascading address levels) plus the live option lists fetched from the
/// backend `get_locations` cascade. Free-text fields stay in the view's
/// controllers and are assembled into [SignupData] when leaving the wizard.
class SignupState extends Equatable {
  final String? suffix;
  final String? sex;

  final String? region;
  final String? province;
  final String? municipality;
  final String? barangay;

  final List<String> regionOptions;
  final List<String> provinceOptions;
  final List<String> municipalityOptions;
  final List<String> barangayOptions;

  // Address levels currently loading: any of 'region','province',
  // 'municipality','barangay'. Drives per-field loading hints.
  final Set<String> loadingLocations;

  const SignupState({
    this.suffix,
    this.sex,
    this.region,
    this.province,
    this.municipality,
    this.barangay,
    this.regionOptions = const [],
    this.provinceOptions = const [],
    this.municipalityOptions = const [],
    this.barangayOptions = const [],
    this.loadingLocations = const {},
  });

  SignupState copyWith({
    String? suffix,
    String? sex,
    String? region,
    String? province,
    String? municipality,
    String? barangay,
    List<String>? regionOptions,
    List<String>? provinceOptions,
    List<String>? municipalityOptions,
    List<String>? barangayOptions,
    Set<String>? loadingLocations,
  }) {
    return SignupState(
      suffix: suffix ?? this.suffix,
      sex: sex ?? this.sex,
      region: region ?? this.region,
      province: province ?? this.province,
      municipality: municipality ?? this.municipality,
      barangay: barangay ?? this.barangay,
      regionOptions: regionOptions ?? this.regionOptions,
      provinceOptions: provinceOptions ?? this.provinceOptions,
      municipalityOptions: municipalityOptions ?? this.municipalityOptions,
      barangayOptions: barangayOptions ?? this.barangayOptions,
      loadingLocations: loadingLocations ?? this.loadingLocations,
    );
  }

  /// copyWith can't null-out the address levels (its `?? this` keeps the old
  /// value), so cascade resets rebuild the address slice explicitly.
  SignupState withAddress({
    String? region,
    String? province,
    String? municipality,
    String? barangay,
  }) {
    return SignupState(
      suffix: suffix,
      sex: sex,
      region: region,
      province: province,
      municipality: municipality,
      barangay: barangay,
      regionOptions: regionOptions,
      provinceOptions: provinceOptions,
      municipalityOptions: municipalityOptions,
      barangayOptions: barangayOptions,
      loadingLocations: loadingLocations,
    );
  }

  @override
  List<Object?> get props => [
        suffix,
        sex,
        region,
        province,
        municipality,
        barangay,
        regionOptions,
        provinceOptions,
        municipalityOptions,
        barangayOptions,
        loadingLocations,
      ];
}
