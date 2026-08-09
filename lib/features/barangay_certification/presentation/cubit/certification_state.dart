import 'package:equatable/equatable.dart';
import '../../domain/entities/certification_application.dart';

enum CertificationStatus { editing, submitting, submitted, failed }

class CertificationState extends Equatable {
  final CertificationApplication data;
  final int currentStep; // 0..3
  final CertificationStatus status;
  final CertificationResult? result;
  final String? errorMessage;

  // Live address options fetched from the backend `get_locations` cascade.
  final List<String> regionOptions;
  final List<String> provinceOptions;
  final List<String> cityOptions;
  final List<String> barangayOptions;

  // Address levels currently being fetched: any of 'region','province',
  // 'city','barangay'. Drives per-field loading hints.
  final Set<String> loadingLocations;

  // Field names that were autofilled from the logged-in resident's profile
  // (MYSELF flow) and should therefore be locked. Keyed by the field name
  // (e.g. 'email', 'region'). Captured once at autofill time so editing an
  // initially-blank field doesn't retroactively lock it.
  final Set<String> lockedFields;

  static const int totalSteps = 4;

  const CertificationState({
    this.data = const CertificationApplication(),
    this.currentStep = 0,
    this.status = CertificationStatus.editing,
    this.result,
    this.errorMessage,
    this.regionOptions = const [],
    this.provinceOptions = const [],
    this.cityOptions = const [],
    this.barangayOptions = const [],
    this.loadingLocations = const {},
    this.lockedFields = const {},
  });

  bool get isLastStep => currentStep == totalSteps - 1;

  CertificationState copyWith({
    CertificationApplication? data,
    int? currentStep,
    CertificationStatus? status,
    CertificationResult? result,
    String? errorMessage,
    List<String>? regionOptions,
    List<String>? provinceOptions,
    List<String>? cityOptions,
    List<String>? barangayOptions,
    Set<String>? loadingLocations,
    Set<String>? lockedFields,
  }) {
    return CertificationState(
      data: data ?? this.data,
      currentStep: currentStep ?? this.currentStep,
      status: status ?? this.status,
      result: result ?? this.result,
      errorMessage: errorMessage ?? this.errorMessage,
      regionOptions: regionOptions ?? this.regionOptions,
      provinceOptions: provinceOptions ?? this.provinceOptions,
      cityOptions: cityOptions ?? this.cityOptions,
      barangayOptions: barangayOptions ?? this.barangayOptions,
      loadingLocations: loadingLocations ?? this.loadingLocations,
      lockedFields: lockedFields ?? this.lockedFields,
    );
  }

  @override
  List<Object?> get props => [
        data,
        currentStep,
        status,
        result,
        errorMessage,
        regionOptions,
        provinceOptions,
        cityOptions,
        barangayOptions,
        loadingLocations,
        lockedFields,
      ];
}
