import 'dart:convert';

import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/secure_storage.dart';
import '../../../../core/utils/validators.dart';
import '../../data/datasources/barangay_id_remote_datasource.dart';
import '../../domain/entities/barangay_id_application.dart';
import '../../domain/entities/barangay_id_options.dart';
import 'barangay_id_state.dart';

/// Drives the Barangay ID wizard. Single source of truth for the draft form,
/// current step, picked documents, and the submission result.
class BarangayIdCubit extends Cubit<BarangayIdState> {
  final BarangayIdRemoteDataSource _remote;

  BarangayIdCubit(this._remote) : super(const BarangayIdState());

  static const String documentType = 'Barangay ID';

  void update(
    BarangayIdApplication Function(BarangayIdApplication data) change,
  ) {
    emit(state.copyWith(data: change(state.data)));
  }

  /// Prefill the application from the resident profile cached in secure storage
  /// at login/sign-up (the backend `data` payload). Best-effort: any missing key
  /// is simply left blank, dropdown-backed values (sex, civil status, barangay,
  /// blood type, relationship) are only applied when they match an allowed
  /// option, and email / contact are only applied when they pass validation.
  ///
  /// Email and Contact Number are additionally locked (read-only) once filled —
  /// these are the resident's verified contact details. Every other prefilled
  /// field stays editable so the resident can correct it.
  Future<void> autofillFromCurrentUser() async {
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
        if (v != null && v.toString().trim().isNotEmpty) {
          return v.toString().trim();
        }
      }
      return '';
    }

    // Match a cached value to one of [options] case-insensitively; null when it
    // isn't a valid option (so a DropdownButtonFormField won't assert).
    String? option(List<String> options, List<String> keys) {
      final value = str(keys);
      if (value.isEmpty) return null;
      final upper = value.toUpperCase();
      for (final o in options) {
        if (o.toUpperCase() == upper) return o;
      }
      return null;
    }

    // Step 1 — Applicant Information
    final firstName = str(['first_name', 'firstname']);
    final middleName = str(['middle_name', 'middlename']);
    final lastName = str(['last_name', 'lastname']);
    final sex = option(BarangayIdOptions.sexes, ['sex', 'gender']);
    final civilStatus = option(BarangayIdOptions.civilStatuses, [
      'civil_status',
      'civilStatus',
    ]);
    final dobRaw = str(['date_of_birth', 'birth_date', 'birthdate']);
    final dob = dobRaw.isEmpty ? null : DateTime.tryParse(dobRaw);
    final placeOfBirth = str(['place_of_birth', 'birth_place']);
    final nationality = str(['nationality', 'citizenship']);

    // Only autofill email / contact when the cached value passes the same
    // validation the form enforces; an invalid or absent value is left blank.
    final emailRaw = str(['email', 'email_address']);
    final email = Validators.email(emailRaw) == null ? emailRaw : '';
    final contactRaw = str(['contact_number', 'mobile_number', 'contact_no']);
    final contact = Validators.mobile(contactRaw) == null ? contactRaw : '';

    // Step 2 — Residential Address. The address levels are live `get_locations`
    // values, so take the cached strings as-is (null when absent) rather than
    // matching a static option list. ensureAddressOptions() then loads each
    // level's option list so the dropdowns can display the prefilled values.
    String? strOrNull(List<String> keys) {
      final v = str(keys);
      return v.isEmpty ? null : v;
    }

    final region = strOrNull(['region']);
    final province = strOrNull(['province']);
    final city = strOrNull(['city', 'municipality', 'city_municipality']);
    final barangay = strOrNull(['barangay']);
    final sitio = str(['sitio_purok', 'sitio', 'purok', 'subdivision']);
    final street = str(['street_address', 'house_street', 'street', 'address']);
    final years = str(['years_of_residency', 'years_residency']);

    // Step 3 — Identification Details
    final occupation = str(['occupation', 'job', 'profession']);
    final bloodType = option(BarangayIdOptions.bloodTypes, [
      'blood_type',
      'bloodtype',
    ]);
    final emergencyName = str(['emergency_contact_name', 'emergency_name']);
    final emergencyNumber = str([
      'emergency_contact_number',
      'emergency_number',
    ]);
    final emergencyRelationship = option(BarangayIdOptions.relationships, [
      'emergency_relationship',
      'emergency_contact_relationship',
    ]);

    // Lock only the verified contact details we actually prefilled.
    final locked = <String>{
      ...state.lockedFields,
      if (email.isNotEmpty) 'email',
      if (contact.isNotEmpty) 'contactNumber',
    };

    String keep(String value, String current) =>
        value.isEmpty ? current : value;

    final d = state.data;
    emit(
      state.copyWith(
        data: d.copyWith(
          firstName: keep(firstName, d.firstName),
          middleName: keep(middleName, d.middleName),
          lastName: keep(lastName, d.lastName),
          sex: sex ?? d.sex,
          civilStatus: civilStatus ?? d.civilStatus,
          dateOfBirth: dob ?? d.dateOfBirth,
          placeOfBirth: keep(placeOfBirth, d.placeOfBirth),
          nationality: keep(nationality, d.nationality),
          email: keep(email, d.email),
          contactNumber: keep(contact, d.contactNumber),
          region: region ?? d.region,
          province: province ?? d.province,
          city: city ?? d.city,
          barangay: barangay ?? d.barangay,
          sitioPurok: keep(sitio, d.sitioPurok),
          streetAddress: keep(street, d.streetAddress),
          yearsOfResidency: keep(years, d.yearsOfResidency),
          occupation: keep(occupation, d.occupation),
          bloodType: bloodType ?? d.bloodType,
          emergencyContactName: keep(emergencyName, d.emergencyContactName),
          emergencyContactNumber: keep(
            emergencyNumber,
            d.emergencyContactNumber,
          ),
          emergencyRelationship:
              emergencyRelationship ?? d.emergencyRelationship,
        ),
        lockedFields: locked,
      ),
    );
  }

  /// Set or clear a verification-document slot. Passing null clears it.
  void setDocument(BarangayIdDocSlot slot, UploadedDoc? doc) {
    if (doc == null) {
      emit(state.copyWith(data: state.data.clearDoc(slot)));
      return;
    }
    emit(
      state.copyWith(
        data: switch (slot) {
          BarangayIdDocSlot.applicantPhoto => state.data.copyWith(
            applicantPhoto: doc,
          ),
          BarangayIdDocSlot.governmentId => state.data.copyWith(
            governmentId: doc,
          ),
          BarangayIdDocSlot.proofOfResidency => state.data.copyWith(
            proofOfResidency: doc,
          ),
          BarangayIdDocSlot.birthCertificate => state.data.copyWith(
            birthCertificate: doc,
          ),
        },
      ),
    );
  }

  // ---- Cascading address picker (backend `get_locations`) -------------------

  /// Load whatever address option lists are missing for the current selection.
  /// Safe to call every time the address step builds — already-loaded levels
  /// are skipped.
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
    emit(
      state.copyWith(
        data: state.data.copyWithAddress(
          region: region,
          province: null,
          city: null,
          barangay: null,
        ),
        provinceOptions: const [],
        cityOptions: const [],
        barangayOptions: const [],
      ),
    );
    if (region != null && region.isNotEmpty) await _loadProvinces(region);
  }

  /// Pick a province; clears city/barangay and reloads cities.
  Future<void> selectProvince(String? province) async {
    final region = state.data.region;
    emit(
      state.copyWith(
        data: state.data.copyWithAddress(
          province: province,
          city: null,
          barangay: null,
        ),
        cityOptions: const [],
        barangayOptions: const [],
      ),
    );
    if (region != null && province != null && province.isNotEmpty) {
      await _loadCities(region, province);
    }
  }

  /// Pick a city/municipality; clears barangay and reloads barangays.
  Future<void> selectCity(String? city) async {
    final region = state.data.region;
    final province = state.data.province;
    emit(
      state.copyWith(
        data: state.data.copyWithAddress(city: city, barangay: null),
        barangayOptions: const [],
      ),
    );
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
      'province',
      () => _remote.getLocations(region: region),
    );
    emit(state.copyWith(provinceOptions: items));
  }

  Future<void> _loadCities(String region, String province) async {
    final items = await _fetchLocations(
      'city',
      () => _remote.getLocations(region: region, province: province),
    );
    emit(state.copyWith(cityOptions: items));
  }

  Future<void> _loadBarangays(
    String region,
    String province,
    String city,
  ) async {
    final items = await _fetchLocations(
      'barangay',
      () =>
          _remote.getLocations(region: region, province: province, city: city),
    );
    emit(state.copyWith(barangayOptions: items));
  }

  /// Runs [call] while marking [level] as loading; returns `[]` on failure so a
  /// network hiccup just leaves the dropdown empty rather than crashing.
  Future<List<String>> _fetchLocations(
    String level,
    Future<List<String>> Function() call,
  ) async {
    emit(state.copyWith(loadingLocations: {...state.loadingLocations, level}));
    try {
      return await call();
    } catch (_) {
      return const [];
    } finally {
      emit(
        state.copyWith(
          loadingLocations: state.loadingLocations.difference({level}),
        ),
      );
    }
  }

  void nextStep() {
    if (state.currentStep < BarangayIdState.totalSteps - 1) {
      emit(state.copyWith(currentStep: state.currentStep + 1));
    }
  }

  void prevStep() {
    if (state.currentStep > 0) {
      emit(state.copyWith(currentStep: state.currentStep - 1));
    }
  }

  /// Submit the draft (with documents) to the backend `submit_barangay_id`.
  Future<void> submit() async {
    emit(state.copyWith(status: BarangayIdStatus.submitting));
    try {
      final res = await _remote.submitBarangayId(state.data);
      if (res['status'] == true) {
        emit(
          state.copyWith(
            status: BarangayIdStatus.submitted,
            result: BarangayIdResult(
              applicationNumber: (res['application_number'] ?? '').toString(),
              documentType: (res['document_type'] ?? documentType).toString(),
              submissionDate:
                  DateTime.tryParse(
                    (res['submission_date'] ?? '').toString(),
                  ) ??
                  DateTime.now(),
            ),
          ),
        );
      } else {
        emit(
          state.copyWith(
            status: BarangayIdStatus.failed,
            errorMessage: (res['message'] ?? 'Submission failed').toString(),
          ),
        );
      }
    } catch (e) {
      emit(
        state.copyWith(
          status: BarangayIdStatus.failed,
          errorMessage: e.toString(),
        ),
      );
    }
  }
}
