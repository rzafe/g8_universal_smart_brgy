/// Static dropdown option lists for the clearance wizard.
///
/// Address levels (region/province/city/barangay) are fetched live from the
/// backend `get_locations` cascade (see `ClearanceCubit`), so no address lists
/// live here.
class ClearanceOptions {
  ClearanceOptions._();

  static const List<String> requesterTypes = [
    'MYSELF',
    'OTHER',
  ];

  static const List<String> purposes = [
    'FIRST-TIME JOB SEEKER',
    'LATE REGISTRATION OF BIRTH CERTIFICATE',
    'LOCAL EMPLOYMENT',
    'RESIDENCY',
    'RESIDENCY FOR LATE',
    'BARANGAY BUSINESS PERMIT',
    'BUSINESS CLEARANCE',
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
