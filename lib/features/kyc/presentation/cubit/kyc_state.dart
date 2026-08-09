import 'package:equatable/equatable.dart';
import '../../domain/entities/kyc_application.dart';

/// `loading` covers the initial profile prefetch (the wizard shows a spinner
/// until it resolves so the step controllers prefill correctly).
enum KycStatus { loading, editing, submitting, submitted, failed }

class KycState extends Equatable {
  final KycApplication data;
  final int currentStep; // 0..2
  final KycStatus status;
  final KycResult? result;
  final String? errorMessage;

  // Live address cascade options (region/province/municipality/barangay) from
  // `get_locations`, plus the levels currently loading.
  final List<String> regionOptions;
  final List<String> provinceOptions;
  final List<String> municipalityOptions;
  final List<String> barangayOptions;
  final Set<String> loadingLocations;

  static const int totalSteps = 3;

  const KycState({
    this.data = const KycApplication(),
    this.currentStep = 0,
    this.status = KycStatus.loading,
    this.result,
    this.errorMessage,
    this.regionOptions = const [],
    this.provinceOptions = const [],
    this.municipalityOptions = const [],
    this.barangayOptions = const [],
    this.loadingLocations = const {},
  });

  bool get isLastStep => currentStep == totalSteps - 1;

  KycState copyWith({
    KycApplication? data,
    int? currentStep,
    KycStatus? status,
    KycResult? result,
    String? errorMessage,
    List<String>? regionOptions,
    List<String>? provinceOptions,
    List<String>? municipalityOptions,
    List<String>? barangayOptions,
    Set<String>? loadingLocations,
  }) {
    return KycState(
      data: data ?? this.data,
      currentStep: currentStep ?? this.currentStep,
      status: status ?? this.status,
      result: result ?? this.result,
      errorMessage: errorMessage ?? this.errorMessage,
      regionOptions: regionOptions ?? this.regionOptions,
      provinceOptions: provinceOptions ?? this.provinceOptions,
      municipalityOptions: municipalityOptions ?? this.municipalityOptions,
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
        regionOptions,
        provinceOptions,
        municipalityOptions,
        barangayOptions,
        loadingLocations,
      ];
}
