/// Static dropdown options for the KYC verification wizard. Address levels
/// (province/municipality/barangay) are fetched live from the backend
/// `get_locations` cascade, so they don't live here.
class KycOptions {
  KycOptions._();

  static const List<String> suffixes = ['Jr.', 'Sr.', 'II', 'III', 'IV', 'V'];

  static const List<String> sexes = ['MALE', 'FEMALE'];

  static const List<String> civilStatuses = [
    'SINGLE',
    'MARRIED',
    'WIDOWED',
    'SEPARATED',
    'DIVORCED',
  ];

  /// Accepted valid government-issued IDs.
  static const List<String> idTypes = [
    'Philippine Passport',
    "Driver's License",
    'UMID',
    'PhilSys (National ID)',
    'SSS ID',
    'GSIS ID',
    'PRC ID',
    'Postal ID',
    "Voter's ID",
    'PhilHealth ID',
    'TIN ID',
    'Senior Citizen ID',
  ];
}
