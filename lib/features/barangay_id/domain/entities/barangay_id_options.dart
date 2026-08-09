/// Static dropdown option lists for the Barangay ID wizard. Sample data — swap
/// for real reference data later.
class BarangayIdOptions {
  BarangayIdOptions._();

  static const List<String> sexes = ['MALE', 'FEMALE'];

  static const List<String> civilStatuses = [
    'SINGLE',
    'MARRIED',
    'WIDOWED',
    'ANNULLED',
    'SEPARATED',
    'DIVORCED',
  ];

  static const List<String> bloodTypes = [
    'A+',
    'A-',
    'B+',
    'B-',
    'AB+',
    'AB-',
    'O+',
    'O-',
    'N/A',
  ];

  static const List<String> relationships = [
    'Father',
    'Mother',
    'Son',
    'Daughter',
    'Spouse',
    'Sibling',
    'Guardian',
    'Grandparent',
    'Grandchild',
    'Other',
  ];
}
