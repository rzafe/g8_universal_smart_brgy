import 'package:equatable/equatable.dart';
import '../../../../core/widgets/app_date_field.dart';

/// A single row from the unified `list_my_requests` backend action, covering
/// all 4 certificate types stored in `app_document_requests`.
class RequestSummary extends Equatable {
  final String applicationNumber;
  final String documentType;
  final String status;
  final String createdAt;

  const RequestSummary({
    required this.applicationNumber,
    required this.documentType,
    required this.status,
    required this.createdAt,
  });

  factory RequestSummary.fromJson(Map<String, dynamic> json) {
    return RequestSummary(
      applicationNumber: (json['application_number'] ?? '').toString(),
      documentType: (json['document_type'] ?? '').toString(),
      status: (json['status'] ?? '').toString(),
      createdAt: (json['created_at'] ?? '').toString(),
    );
  }

  String get documentTypeLabel {
    switch (documentType.toUpperCase()) {
      case 'INDIGENCY':
        return 'Certificate of Indigency';
      case 'CLEARANCE':
        return 'Barangay Clearance';
      case 'RESIDENCY':
        return 'Certificate of Residency';
      case 'BARANGAY_CERT':
        return 'Barangay Certification';
      default:
        return documentType;
    }
  }

  /// `created_at` arrives as an ISO 8601 string (backend `serialize_row`
  /// calls `.isoformat()` on the datetime). Falls back to the raw string if
  /// it can't be parsed (e.g. empty).
  String get displayDate {
    final parsed = DateTime.tryParse(createdAt);
    return parsed != null ? AppDateField.format(parsed) : createdAt;
  }

  @override
  List<Object?> get props => [applicationNumber, documentType, status, createdAt];
}
