import 'package:equatable/equatable.dart';
import '../../domain/entities/document_type.dart';
import '../../domain/entities/update_item.dart';

enum DashboardStatus { initial, loading, loaded }

class DashboardState extends Equatable {
  final DashboardStatus status;
  final String userName;
  final List<UpdateItem> updates;
  final List<DocumentType> documents;

  /// Tri-state KYC status from the backend (`VERIFIED` / `PENDING` /
  /// `NOT_VERIFIED` / `REJECTED`). Empty until the profile loads.
  final String verificationStatus;

  const DashboardState({
    this.status = DashboardStatus.initial,
    this.userName = '',
    this.updates = const [],
    this.documents = const [],
    this.verificationStatus = '',
  });

  bool get isVerified => verificationStatus.toUpperCase() == 'VERIFIED';
  bool get isPending => verificationStatus.toUpperCase() == 'PENDING';

  DashboardState copyWith({
    DashboardStatus? status,
    String? userName,
    List<UpdateItem>? updates,
    List<DocumentType>? documents,
    String? verificationStatus,
  }) {
    return DashboardState(
      status: status ?? this.status,
      userName: userName ?? this.userName,
      updates: updates ?? this.updates,
      documents: documents ?? this.documents,
      verificationStatus: verificationStatus ?? this.verificationStatus,
    );
  }

  @override
  List<Object?> get props =>
      [status, userName, updates, documents, verificationStatus];
}
