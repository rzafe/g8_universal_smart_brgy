import 'package:flutter_test/flutter_test.dart';
import 'package:smart_barangay/features/my_requests/domain/entities/request_summary.dart';

void main() {
  group('RequestSummary', () {
    test('fromJson maps backend fields', () {
      final r = RequestSummary.fromJson({
        'application_number': 'CI1',
        'document_type': 'INDIGENCY',
        'status': 'PENDING',
        'created_at': '2026-06-09T10:00:00',
      });

      expect(r.applicationNumber, 'CI1');
      expect(r.documentType, 'INDIGENCY');
      expect(r.status, 'PENDING');
      expect(r.createdAt, '2026-06-09T10:00:00');
    });

    test('fromJson defaults missing fields to empty string', () {
      final r = RequestSummary.fromJson(const {});
      expect(r.applicationNumber, '');
      expect(r.documentType, '');
      expect(r.status, '');
      expect(r.createdAt, '');
    });

    test('documentTypeLabel maps known backend codes to display labels', () {
      expect(RequestSummary.fromJson({'document_type': 'INDIGENCY'}).documentTypeLabel,
          'Certificate of Indigency');
      expect(RequestSummary.fromJson({'document_type': 'CLEARANCE'}).documentTypeLabel,
          'Barangay Clearance');
      expect(RequestSummary.fromJson({'document_type': 'RESIDENCY'}).documentTypeLabel,
          'Certificate of Residency');
      expect(RequestSummary.fromJson({'document_type': 'BARANGAY_CERT'}).documentTypeLabel,
          'Barangay Certification');
    });

    test('documentTypeLabel falls back to the raw value for unknown codes', () {
      expect(RequestSummary.fromJson({'document_type': 'SOMETHING_NEW'}).documentTypeLabel,
          'SOMETHING_NEW');
    });

    test('displayDate formats a valid ISO created_at as MM/DD/YYYY', () {
      final r = RequestSummary.fromJson(
          {'created_at': '2026-06-09T10:00:00'});
      expect(r.displayDate, '06/09/2026');
    });

    test('displayDate falls back to the raw string when unparsable', () {
      final r = RequestSummary.fromJson({'created_at': ''});
      expect(r.displayDate, '');
    });

    test('equatable equality is based on all four fields', () {
      final a = RequestSummary.fromJson({
        'application_number': 'CI1', 'document_type': 'INDIGENCY',
        'status': 'PENDING', 'created_at': '2026-06-09T10:00:00',
      });
      final b = RequestSummary.fromJson({
        'application_number': 'CI1', 'document_type': 'INDIGENCY',
        'status': 'PENDING', 'created_at': '2026-06-09T10:00:00',
      });
      expect(a, equals(b));
    });
  });
}
