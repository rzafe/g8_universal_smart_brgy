import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/datasources/locations_remote_datasource.dart';
import 'signup_state.dart';

/// Drives the sign-up wizard's dropdowns: the static suffix/sex pickers and the
/// cascading region → province → municipality → barangay address picker
/// (backed by the `get_locations` endpoint).
class SignupCubit extends Cubit<SignupState> {
  final LocationsRemoteDataSource _locations;

  SignupCubit(this._locations) : super(const SignupState());

  void setSuffix(String? v) => emit(state.copyWith(suffix: v));
  void setSex(String? v) => emit(state.copyWith(sex: v));

  /// Load whatever address option lists are missing for the current selection.
  /// Safe to call every time the Address step builds.
  Future<void> ensureAddressOptions() async {
    if (state.regionOptions.isEmpty) await _loadRegions();
    final r = state.region, p = state.province, m = state.municipality;
    if ((r?.isNotEmpty ?? false) && state.provinceOptions.isEmpty) {
      await _loadProvinces(r!);
    }
    if ((p?.isNotEmpty ?? false) && state.municipalityOptions.isEmpty) {
      await _loadMunicipalities(r!, p!);
    }
    if ((m?.isNotEmpty ?? false) && state.barangayOptions.isEmpty) {
      await _loadBarangays(r!, p!, m!);
    }
  }

  Future<void> selectRegion(String? region) async {
    emit(state
        .withAddress(region: region)
        .copyWith(provinceOptions: const [], municipalityOptions: const [], barangayOptions: const []));
    if (region != null && region.isNotEmpty) await _loadProvinces(region);
  }

  Future<void> selectProvince(String? province) async {
    final region = state.region;
    emit(state
        .withAddress(region: region, province: province)
        .copyWith(municipalityOptions: const [], barangayOptions: const []));
    if (region != null && province != null && province.isNotEmpty) {
      await _loadMunicipalities(region, province);
    }
  }

  Future<void> selectMunicipality(String? municipality) async {
    final region = state.region;
    final province = state.province;
    emit(state
        .withAddress(region: region, province: province, municipality: municipality)
        .copyWith(barangayOptions: const []));
    if (region != null && province != null && municipality != null && municipality.isNotEmpty) {
      await _loadBarangays(region, province, municipality);
    }
  }

  void selectBarangay(String? barangay) {
    emit(state.withAddress(
      region: state.region,
      province: state.province,
      municipality: state.municipality,
      barangay: barangay,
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
}
