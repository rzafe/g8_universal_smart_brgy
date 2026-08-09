import 'dart:convert';

import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/app_assets.dart';
import '../../../../core/utils/secure_storage.dart';
import '../../data/datasources/dashboard_remote_datasource.dart';
import '../../domain/entities/document_type.dart';
import '../../domain/entities/update_item.dart';
import 'dashboard_state.dart';

/// Drives the home dashboard. The resident's name + verification come from the
/// backend `get_user` endpoint; updates/documents are still seeded in-memory
/// until their own endpoints exist.
class DashboardCubit extends Cubit<DashboardState> {
  final DashboardRemoteDataSource _remote;

  DashboardCubit(this._remote) : super(const DashboardState());

  /// Prefer the explicit `user_status` from the backend; fall back to the
  /// legacy `is_verified` boolean when status is absent (older cached profiles).
  String _resolveStatus(dynamic userStatus, dynamic isVerified) {
    final status = (userStatus ?? '').toString().trim();
    if (status.isNotEmpty) return status.toUpperCase();
    final verified =
        isVerified == true || isVerified == 1 || isVerified == '1';
    return verified ? 'VERIFIED' : 'NOT_VERIFIED';
  }

  Future<void> loadDashboard() async {
    emit(state.copyWith(status: DashboardStatus.loading));

    String userName = '';
    String verificationStatus = '';
    try {
      final res = await _remote.getUser();
      if (res['status'] == true) {
        userName = (res['user_name'] ?? '').toString();
        verificationStatus = _resolveStatus(res['user_status'], res['is_verified']);
      }
    } catch (_) {
      // Offline / error: fall back to the profile cached at login or sign-up.
      final cached = await SecureStorage.getUserData();
      if (cached != null && cached.isNotEmpty) {
        final data = jsonDecode(cached) as Map<String, dynamic>;
        userName = (data['first_name'] ?? '').toString();
        verificationStatus =
            _resolveStatus(data['user_status'], data['is_verified']);
      }
    }

    const updates = <UpdateItem>[
      UpdateItem(id: 'u1'),
      UpdateItem(id: 'u2'),
      UpdateItem(id: 'u3'),
      UpdateItem(id: 'u4'),
    ];

    const documents = <DocumentType>[
      DocumentType(
        id: 'barangay_clearance',
        label: 'Barangay Clearance',
        tint: DocumentTint.peach,
        icon: AppAssets.rdBrgyClearance,
      ),
      DocumentType(
        id: 'certificate_of_residency',
        label: 'Certificate of Residency',
        tint: DocumentTint.blue,
        icon: AppAssets.rdCertResidency,
      ),
      DocumentType(
        id: 'certificate_of_indigency',
        label: 'Certificate of Indigency',
        tint: DocumentTint.pink,
        icon: AppAssets.rdCertIndigency,
      ),
      DocumentType(
        id: 'barangay_certification',
        label: 'Barangay Certification',
        tint: DocumentTint.green,
        icon: AppAssets.rdBrgyCert,
      ),
    ];

    emit(
      state.copyWith(
        status: DashboardStatus.loaded,
        userName: userName,
        updates: updates,
        documents: documents,
        verificationStatus: verificationStatus,
      ),
    );
  }
}
