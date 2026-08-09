import 'dart:convert';

import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/secure_storage.dart';
import '../../../../core/utils/validators.dart';
import '../../data/datasources/certification_remote_datasource.dart';
import '../../domain/entities/certification_application.dart';
import '../../domain/entities/certification_options.dart';
import 'certification_state.dart';

/// Drives the Barangay Certification wizard. Single source of truth for the
/// draft form, current step, and the submission result.
class CertificationCubit extends Cubit<CertificationState> {
  final CertificationRemoteDataSource _remote;

  CertificationCubit(this._remote) : super(const CertificationState());

  static const String documentType = 'Barangay Certification';

  void update(CertificationApplication Function(CertificationApplication data) change) {
    emit(state.copyWith(data: change(state.data)));
  }

  // ---- Requester type: autofill from the logged-in resident ----------------

  /// React to the "Are you requesting for others?" choice on Step 1.
  /// Selecting MYSELF prefills the Applicant Information step from the resident
  /// profile cached at login; any other choice clears those fields so the user
  /// fills in the other person's details.
  Future<void> setRequesterType(String? requesterType) async {
    update((d) => d.copyWith(requesterType: requesterType));
    if (requesterType == 'MYSELF') {
      await autofillApplicantFromCurrentUser();
    } else {
      clearApplicantInfo();
    }
  }

  /// Prefill the Applicant Information and Residential Address fields from the
  /// profile saved in secure storage at login/sign-up (the backend `data`
  /// payload). Best-effort: any missing key is simply left blank, dropdown-backed
  /// values (sex, civil status) are only applied when they match an allowed
  /// option, and email / contact are only applied when they pass validation.
  Future<void> autofillApplicantFromCurrentUser() async {
    final raw = await SecureStorage.getUserData();
    if (raw == null || raw.isEmpty) return;

    Map<String, dynamic> u;
    try {
      u = jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return;
    }

    String str(List<String> keys) {
      for (final k in keys) {
        final v = u[k];
        if (v != null && v.toString().trim().isNotEmpty) return v.toString().trim();
      }
      return '';
    }

    // Like [str] but returns null when absent — used for the cascading address
    // dropdowns, where an empty string isn't a valid option and would trip
    // DropdownButtonFormField's value-must-be-in-items assertion.
    String? strOrNull(List<String> keys) {
      final v = str(keys);
      return v.isEmpty ? null : v;
    }

    String? option(List<String> options, String value) {
      if (value.isEmpty) return null;
      final upper = value.toUpperCase();
      for (final o in options) {
        if (o.toUpperCase() == upper) return o;
      }
      return null;
    }

    final dobRaw = str(['date_of_birth', 'birth_date', 'birthdate']);
    final dob = dobRaw.isEmpty ? null : DateTime.tryParse(dobRaw);

    // Only autofill email / contact when the cached value passes the same
    // validation the form enforces (validators return null when valid).
    // An invalid or absent value is left blank so the field stays editable.
    final emailRaw = str(['email', 'email_address']);
    final email = Validators.email(emailRaw) == null ? emailRaw : '';
    final contactRaw = str(['contact_number', 'mobile_number', 'contact_no']);
    final contact = Validators.mobile(contactRaw) == null ? contactRaw : '';

    final relationship = 'Self';
    final firstName = str(['first_name', 'firstname']);
    final middleName = str(['middle_name', 'middlename']);
    final lastName = str(['last_name', 'lastname']);
    final sex = option(CertificationOptions.sexes, str(['sex', 'gender']));
    final civilStatus = option(
        CertificationOptions.civilStatuses, str(['civil_status', 'civilStatus']));
    final placeOfBirth = str(['place_of_birth', 'birth_place']);
    final region = strOrNull(['region']);
    final province = strOrNull(['province']);
    final city = strOrNull(['city', 'municipality', 'city_municipality']);
    final barangay = strOrNull(['barangay']);
    final street = str(['street_address', 'house_street', 'street', 'address']);

    // Lock only the fields we actually prefilled. Captured once, here — NOT
    // derived from live form data, so typing into a blank field never locks it.
    final locked = <String>{
      'relationship',
      if (firstName.isNotEmpty) 'firstName',
      if (middleName.isNotEmpty) 'middleName',
      if (lastName.isNotEmpty) 'lastName',
      if (sex != null) 'sex',
      if (civilStatus != null) 'civilStatus',
      if (dob != null) 'dateOfBirth',
      if (placeOfBirth.isNotEmpty) 'placeOfBirth',
      if (email.isNotEmpty) 'email',
      if (contact.isNotEmpty) 'contactNumber',
      if (region != null) 'region',
      if (province != null) 'province',
      if (city != null) 'city',
      if (barangay != null) 'barangay',
      if (street.isNotEmpty) 'streetAddress',
    };

    emit(state.copyWith(
      data: state.data.copyWith(
        relationship: relationship,
        firstName: firstName,
        middleName: middleName,
        lastName: lastName,
        sex: sex,
        civilStatus: civilStatus,
        dateOfBirth: dob,
        placeOfBirth: placeOfBirth,
        email: email,
        contactNumber: contact,
        // Step 3 — Residential Address (prefilled from the same profile).
        region: region,
        province: province,
        city: city,
        barangay: barangay,
        streetAddress: street,
      ),
      lockedFields: locked,
    ));
  }

  /// Reset the self-filled fields (Applicant Information + Residential Address)
  /// when switching away from MYSELF, so a previous self-fill doesn't linger
  /// for another person. Only Step 1 (Request Details) is preserved.
  /// Built via the constructor rather than [CertificationApplication.copyWith]
  /// because copyWith's null-coalescing cannot clear the nullable fields
  /// (relationship, sex, civilStatus, dateOfBirth, address levels) back to null.
  void clearApplicantInfo() {
    final d = state.data;
    emit(state.copyWith(
      data: CertificationApplication(
        // Step 1 — Request Details (preserved)
        requesterType: d.requesterType,
        purpose: d.purpose,
        yearsOfResidency: d.yearsOfResidency,
        // Step 2 — Applicant Information (reset)
        // Step 3 — Residential Address (reset)
      ),
      lockedFields: const {},
    ));
  }

  // ---- Cascading address picker (backend `get_locations`) -------------------

  /// Load whatever address option lists are missing for the current selection.
  /// Safe to call every time Step 3 builds — already-loaded levels are skipped.
  Future<void> ensureAddressOptions() async {
    final d = state.data;
    if (state.regionOptions.isEmpty) await _loadRegions();
    if ((d.region?.isNotEmpty ?? false) && state.provinceOptions.isEmpty) {
      await _loadProvinces(d.region!);
    }
    if ((d.province?.isNotEmpty ?? false) && state.cityOptions.isEmpty) {
      await _loadCities(d.region!, d.province!);
    }
    if ((d.city?.isNotEmpty ?? false) && state.barangayOptions.isEmpty) {
      await _loadBarangays(d.region!, d.province!, d.city!);
    }
  }

  /// Pick a region; clears province/city/barangay and reloads provinces.
  Future<void> selectRegion(String? region) async {
    emit(state.copyWith(
      data: state.data.copyWithAddress(
          region: region, province: null, city: null, barangay: null),
      provinceOptions: const [],
      cityOptions: const [],
      barangayOptions: const [],
    ));
    if (region != null && region.isNotEmpty) await _loadProvinces(region);
  }

  /// Pick a province; clears city/barangay and reloads cities.
  Future<void> selectProvince(String? province) async {
    final region = state.data.region;
    emit(state.copyWith(
      data: state.data
          .copyWithAddress(province: province, city: null, barangay: null),
      cityOptions: const [],
      barangayOptions: const [],
    ));
    if (region != null && province != null && province.isNotEmpty) {
      await _loadCities(region, province);
    }
  }

  /// Pick a city/municipality; clears barangay and reloads barangays.
  Future<void> selectCity(String? city) async {
    final region = state.data.region;
    final province = state.data.province;
    emit(state.copyWith(
      data: state.data.copyWithAddress(city: city, barangay: null),
      barangayOptions: const [],
    ));
    if (region != null && province != null && city != null && city.isNotEmpty) {
      await _loadBarangays(region, province, city);
    }
  }

  /// Pick a barangay (leaf level — nothing below to reload).
  void selectBarangay(String? barangay) {
    emit(state.copyWith(data: state.data.copyWithAddress(barangay: barangay)));
  }

  Future<void> _loadRegions() async {
    final items = await _fetchLocations('region', () => _remote.getLocations());
    emit(state.copyWith(regionOptions: items));
  }

  Future<void> _loadProvinces(String region) async {
    final items = await _fetchLocations(
        'province', () => _remote.getLocations(region: region));
    emit(state.copyWith(provinceOptions: items));
  }

  Future<void> _loadCities(String region, String province) async {
    final items = await _fetchLocations('city',
        () => _remote.getLocations(region: region, province: province));
    emit(state.copyWith(cityOptions: items));
  }

  Future<void> _loadBarangays(
      String region, String province, String city) async {
    final items = await _fetchLocations(
        'barangay',
        () => _remote.getLocations(
            region: region, province: province, city: city));
    emit(state.copyWith(barangayOptions: items));
  }

  /// Runs [call] while marking [level] as loading; returns `[]` on failure so a
  /// network hiccup just leaves the dropdown empty rather than crashing.
  Future<List<String>> _fetchLocations(
      String level, Future<List<String>> Function() call) async {
    emit(state.copyWith(
        loadingLocations: {...state.loadingLocations, level}));
    try {
      return await call();
    } catch (_) {
      return const [];
    } finally {
      emit(state.copyWith(
          loadingLocations: state.loadingLocations.difference({level})));
    }
  }

  void nextStep() {
    if (state.currentStep < CertificationState.totalSteps - 1) {
      emit(state.copyWith(currentStep: state.currentStep + 1));
    }
  }

  void prevStep() {
    if (state.currentStep > 0) {
      emit(state.copyWith(currentStep: state.currentStep - 1));
    }
  }

  /// Submit the draft to the backend `submit_certificate_barangay` endpoint.
  Future<void> submit() async {
    emit(state.copyWith(status: CertificationStatus.submitting));
    try {
      final res = await _remote.submitCertification(state.data);
      if (res['status'] == true) {
        emit(
          state.copyWith(
            status: CertificationStatus.submitted,
            result: CertificationResult(
              applicationNumber: (res['application_number'] ?? '').toString(),
              documentType: (res['document_type'] ?? documentType).toString(),
              submissionDate:
                  DateTime.tryParse((res['submission_date'] ?? '').toString()) ??
                      DateTime.now(),
            ),
          ),
        );
      } else {
        emit(state.copyWith(
          status: CertificationStatus.failed,
          errorMessage: (res['message'] ?? 'Submission failed').toString(),
        ));
      }
    } catch (e) {
      emit(state.copyWith(
        status: CertificationStatus.failed,
        errorMessage: e.toString(),
      ));
    }
  }
}
