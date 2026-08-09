/// Static dropdown option lists for the Certificate of Residency wizard.
///
/// Address levels (region/province/city/barangay) are fetched live from the
/// backend `get_locations` cascade (see `ResidencyCubit`), so no address lists
/// live here.
class ResidencyOptions {
  ResidencyOptions._();

  static const List<String> requesterTypes = [
    'MYSELF',
    'OTHER',
  ];

  static const List<String> purposes = [
    'PWD ID',
    'QC ID APPLICATION',
    'SENIOR',
    'PWD/QC ID APPLICATION',
    'SENIOR/QC ID APPLICATION',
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
