import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../auth/data/datasources/locations_remote_datasource.dart';
import '../../data/datasources/kyc_remote_datasource.dart';
import '../../domain/entities/kyc_application.dart';
import '../../domain/entities/kyc_options.dart';
import 'kyc_state.dart';

/// Drives the KYC wizard: prefills the resident's profile, manages the draft
/// form + current step, the province→municipality→barangay address cascade, and
/// the final submission to `submit_kyc`.
class KycCubit extends Cubit<KycState> {
  final KycRemoteDataSource _remote;
  final LocationsRemoteDataSource _locations;

  KycCubit(this._remote, this._locations) : super(const KycState());

  void update(KycApplication Function(KycApplication data) change) {
    emit(state.copyWith(data: change(state.data)));
  }

  /// Set or clear a Step 3 image slot. Passing null clears it.
  void setDocument(KycDocSlot slot, KycDoc? doc) {
    if (doc == null) {
      emit(state.copyWith(data: state.data.clearDoc(slot)));
      return;
    }
    emit(state.copyWith(
      data: switch (slot) {
        KycDocSlot.govIdFront => state.data.copyWith(govIdFront: doc),
        KycDocSlot.govIdBack => state.data.copyWith(govIdBack: doc),
        KycDocSlot.facePicture => state.data.copyWith(facePicture: doc),
      },
    ));
  }

  void nextStep() {
    if (state.currentStep < KycState.totalSteps - 1) {
      emit(state.copyWith(currentStep: state.currentStep + 1));
    }
  }

  void prevStep() {
    if (state.currentStep > 0) {
      emit(state.copyWith(currentStep: state.currentStep - 1));
    }
  }

  /// Fetch the resident's profile and prefill Steps 1 & 2, then warm up the
  /// address cascade from the prefilled region/province/municipality.
  Future<void> loadProfile() async {
    try {
      final res = await _remote.getProfile();
      final p = (res['data'] as Map?)?.cast<String, dynamic>() ?? const {};
      String s(String k) => (p[k] ?? '').toString();
      String? opt(String k) => s(k).isEmpty ? null : s(k);
      // The backend now stores these fields uppercased (see
      // uppercase_except in register.py/kyc.py), but the dropdown options
      // here are title-case, so match case-insensitively against them.
      String? optMatching(String k, List<String> choices) {
        final raw = s(k);
        if (raw.isEmpty) return null;
        for (final choice in choices) {
          if (choice.toLowerCase() == raw.toLowerCase()) return choice;
        }
        // No matching option — leave unselected rather than pass a value
        // that isn't in the dropdown's item list (which would assert).
        return null;
      }

      emit(state.copyWith(
        status: KycStatus.editing,
        data: state.data.copyWith(
          firstName: s('first_name'),
          middleName: s('middle_name'),
          lastName: s('last_name'),
          suffix: optMatching('suffix_name', KycOptions.suffixes),
          sex: optMatching('sex', KycOptions.sexes),
          civilStatus: optMatching('civil_status', KycOptions.civilStatuses),
          dateOfBirth: DateTime.tryParse(s('date_of_birth')),
          mobileNumber: s('contact_number'),
          email: s('email'),
          region: opt('region'),
          province: opt('province'),
          municipality: opt('municipality'),
          barangay: opt('barangay'),
          residenceNumber: s('street_address'),
        ),
      ));
    } catch (_) {
      // Prefill is best-effort — a failed fetch just leaves the form blank.
      emit(state.copyWith(status: KycStatus.editing));
    }
    await _loadRegions();
    await _warmAddressOptions();
  }

  // ───────────────────────── Address cascade ─────────────────────────
  // The resident selects/verifies region → province → municipality → barangay.
  // Any prefilled levels are kept and their option lists warmed; selecting a
  // level clears the levels beneath it.

  Future<void> _warmAddressOptions() async {
    final d = state.data;
    if ((d.region?.isNotEmpty ?? false) && state.provinceOptions.isEmpty) {
      await _loadProvinces(d.region!);
    }
    if ((d.province?.isNotEmpty ?? false) && state.municipalityOptions.isEmpty) {
      await _loadMunicipalities(d.region!, d.province!);
    }
    if ((d.municipality?.isNotEmpty ?? false) && state.barangayOptions.isEmpty) {
      await _loadBarangays(d.region!, d.province!, d.municipality!);
    }
  }

  Future<void> selectRegion(String? region) async {
    emit(state.copyWith(
      data: state.data.withAddress(region: region),
      provinceOptions: const [],
      municipalityOptions: const [],
      barangayOptions: const [],
    ));
    if (region != null && region.isNotEmpty) await _loadProvinces(region);
  }

  Future<void> selectProvince(String? province) async {
    final region = state.data.region;
    emit(state.copyWith(
      data: state.data.withAddress(region: region, province: province),
      municipalityOptions: const [],
      barangayOptions: const [],
    ));
    if (region != null && province != null && province.isNotEmpty) {
      await _loadMunicipalities(region, province);
    }
  }

  Future<void> selectMunicipality(String? municipality) async {
    final region = state.data.region;
    final province = state.data.province;
    emit(state.copyWith(
      data: state.data
          .withAddress(region: region, province: province, municipality: municipality),
      barangayOptions: const [],
    ));
    if (region != null && province != null && municipality != null && municipality.isNotEmpty) {
      await _loadBarangays(region, province, municipality);
    }
  }

  void selectBarangay(String? barangay) {
    emit(state.copyWith(
      data: state.data.withAddress(
        region: state.data.region,
        province: state.data.province,
        municipality: state.data.municipality,
        barangay: barangay,
      ),
    ));
  }

  Future<void> _loadRegions() async {
    final items = await _fetch('region', () => _locations.getLocations());
    emit(state.copyWith(regionOptions: items));
  }

  Future<void> _loadProvinces(String region) async {
    final items =
        await _fetch('province', () => _locations.getLocations(region: region));
    emit(state.copyWith(provinceOptions: items));
  }

  Future<void> _loadMunicipalities(String region, String province) async {
    final items = await _fetch('municipality',
        () => _locations.getLocations(region: region, province: province));
    emit(state.copyWith(municipalityOptions: items));
  }

  Future<void> _loadBarangays(
      String region, String province, String municipality) async {
    final items = await _fetch(
        'barangay',
        () => _locations.getLocations(
            region: region, province: province, municipality: municipality));
    emit(state.copyWith(barangayOptions: items));
  }

  /// Runs [call] while marking [level] loading; returns `[]` on failure so a
  /// network hiccup just leaves the dropdown empty rather than crashing.
  Future<List<String>> _fetch(
      String level, Future<List<String>> Function() call) async {
    emit(state.copyWith(loadingLocations: {...state.loadingLocations, level}));
    try {
      return await call();
    } catch (_) {
      return const [];
    } finally {
      emit(state.copyWith(
          loadingLocations: state.loadingLocations.difference({level})));
    }
  }

  /// Submit the draft to `submit_kyc`.
  Future<void> submit() async {
    emit(state.copyWith(status: KycStatus.submitting));
    try {
      final res = await _remote.submitKyc(state.data);
      if (res['status'] == true) {
        emit(state.copyWith(
          status: KycStatus.submitted,
          result: KycResult(
            submissionDate:
                DateTime.tryParse((res['submission_date'] ?? '').toString()) ??
                    DateTime.now(),
          ),
        ));
      } else {
        emit(state.copyWith(
          status: KycStatus.failed,
          errorMessage: (res['message'] ?? 'Submission failed').toString(),
        ));
      }
    } catch (e) {
      emit(state.copyWith(
        status: KycStatus.failed,
        errorMessage: e.toString(),
      ));
    }
  }
}
