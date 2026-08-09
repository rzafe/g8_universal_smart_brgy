/// Static dropdown option lists for the Certificate of Indigency wizard.
///
/// Address levels (region/province/city/barangay) are fetched live from the
/// backend `get_locations` cascade (see `IndigencyCubit`), so no address lists
/// live here.
class IndigencyOptions {
  IndigencyOptions._();

  static const List<String> requesterTypes = [
    'MYSELF',
    'OTHER',
  ];

  static const List<String> purposes = [
    'UNBOUND ELDERLY FOUNDATION',
    'SOCIAL WELFARE ASSISTANCE',
    'SOCIAL WELFARE ASSISTANCE (PDAO)',
    'SSDD-CAPITAL ASSISTANCE',
    'PHILIPPINE HEALTH INSURANCE CORPORATION',
    'PAO',
    'MERALCO LIFELINE DISCOUNT',
    'MEDICAL/FINANCIAL ASSISTANCE',
    'DEPARTMENT OF SOCIAL WELFARE AND DEVELOPMENT',
    'DOG BITE',
    'BURIAL ASSISTANCE',
    'BALIK PROBINSYA',
    'DSWD EDUCATIONAL ASSISTANCE',
    'SCHOLARSHIP (CHED)',
    'SCHOLARSHIP (QCYDO)',
    'SCHOLARSHIP APPLICATION',
    'SCHOLARSHIP APPLICATION (DOST)',
    'SCHOOL REQUIREMENT',
    'SCHOLARSHIP (SPECIAL PROGRAM FOR EMPLOYMENT OF STUDENTS)',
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
