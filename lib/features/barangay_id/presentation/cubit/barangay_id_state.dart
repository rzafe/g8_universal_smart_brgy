import 'package:equatable/equatable.dart';
import '../../domain/entities/barangay_id_application.dart';

enum BarangayIdStatus { editing, submitting, submitted, failed }

class BarangayIdState extends Equatable {
  final BarangayIdApplication data;
  final int currentStep; // 0..4
  final BarangayIdStatus status;
  final BarangayIdResult? result;
  final String? errorMessage;

  /// Field names autofilled from the logged-in resident's profile and therefore
  /// locked (read-only) on the form. Captured once at autofill time.
  final Set<String> lockedFields;

  // Live address options fetched from the backend `get_locations` cascade.
  final List<String> regionOptions;
  final List<String> provinceOptions;
  final List<String> cityOptions;
  final List<String> barangayOptions;

  // Address levels currently being fetched: any of 'region','province',
  // 'city','barangay'. Drives per-field loading hints.
  final Set<String> loadingLocations;

  static const int totalSteps = 5;

  const BarangayIdState({
    this.data = const BarangayIdApplication(),
    this.currentStep = 0,
    this.status = BarangayIdStatus.editing,
    this.result,
    this.errorMessage,
    this.lockedFields = const {},
    this.regionOptions = const [],
    this.provinceOptions = const [],
    this.cityOptions = const [],
    this.barangayOptions = const [],
    this.loadingLocations = const {},
  });

  bool get isLastStep => currentStep == totalSteps - 1;

  BarangayIdState copyWith({
    BarangayIdApplication? data,
    int? currentStep,
    BarangayIdStatus? status,
    BarangayIdResult? result,
    String? errorMessage,
    Set<String>? lockedFields,
    List<String>? regionOptions,
    List<String>? provinceOptions,
    List<String>? cityOptions,
    List<String>? barangayOptions,
    Set<String>? loadingLocations,
  }) {
    return BarangayIdState(
      data: data ?? this.data,
      currentStep: currentStep ?? this.currentStep,
      status: status ?? this.status,
      result: result ?? this.result,
      errorMessage: errorMessage ?? this.errorMessage,
      lockedFields: lockedFields ?? this.lockedFields,
      regionOptions: regionOptions ?? this.regionOptions,
      provinceOptions: provinceOptions ?? this.provinceOptions,
      cityOptions: cityOptions ?? this.cityOptions,
      barangayOptions: barangayOptions ?? this.barangayOptions,
      loadingLocations: loadingLocations ?? this.loadingLocations,
    );
  }

  @override
  List<Object?> get props => [
    data,
    currentStep,
    status,
    result,
    errorMessage,
    lockedFields,
    regionOptions,
    provinceOptions,
    cityOptions,
    barangayOptions,
    loadingLocations,
  ];
}
