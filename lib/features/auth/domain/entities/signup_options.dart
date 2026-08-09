/// Static dropdown options for the sign-up wizard. Address levels
/// (region/province/municipality/barangay) are fetched live from the backend
/// `get_locations` cascade, so they don't live here.
class SignupOptions {
  SignupOptions._();

  static const List<String> suffixes = [
    'Jr.',
    'Sr.',
    'II',
    'III',
    'IV',
    'V',
  ];

  static const List<String> sexes = ['MALE', 'FEMALE'];
}
