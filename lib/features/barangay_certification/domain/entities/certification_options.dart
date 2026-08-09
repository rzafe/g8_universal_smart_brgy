/// Static dropdown option lists for the Barangay Certification wizard.
///
/// Address levels (region/province/city/barangay) are fetched live from the
/// backend `get_locations` cascade (see `CertificationCubit`), so no address lists
/// live here.
class CertificationOptions {
  CertificationOptions._();

  static const List<String> requesterTypes = [
    'MYSELF',
    'OTHER',
  ];

  static const List<String> purposes = [
    'COHABITATION',
    'GOOD MORAL',
    'GUARDIANSHIP CERTIFICATION',
    'NON RESIDENCY',
    'NOT COVID TEST',
    'NOT PUI PUM COVID TEST',
    'PWD ID',
    'SOLO PARENT',
    'TRANSFER ADDRESS',
    'VISA EXTENSION',
    'OTHERS',
  ];

  static const List<String> relationships = [
    'Self',
    'Father',
    'Mother',
    'Son',
    'Daughter',
    'Spouse',
    'Sibling',
    'Guardian',
    'Grandparent',
    'Grandchild',
    'Authorized Representative',
    'Other',
  ];

  static const List<String> sexes = ['MALE', 'FEMALE'];

  static const List<String> civilStatuses = [
    'SINGLE',
    'MARRIED',
    'WIDOWED',
    'ANNULLED',
    'SEPARATED',
    'DIVORCED',
  ];
}
