/// Fixed reason options for the Delete Account screen. Must match the
/// backend's REASONS list in endpoints/delete_account.py.
class DeleteAccountOptions {
  DeleteAccountOptions._();

  static const String others = 'OTHERS';

  static const List<String> reasons = [
    'No longer using the app',
    'Privacy/security concerns',
    'Created a duplicate account',
    'Moved out of the barangay',
    others,
  ];
}
