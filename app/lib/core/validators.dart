/// Form validation rules. They mirror the server-side rules in
/// backend/src/validators/schemas.js so bad data is caught before sending.
class Validators {
  Validators._();

  static String? requiredText(String? value, String field, {int max = 120}) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return '$field is required';
    if (v.length > max) return '$field must be $max characters or fewer';
    return null;
  }

  static String? positiveInt(String? value, String field, {int min = 1, int max = 1000}) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return '$field is required';
    final n = int.tryParse(v);
    if (n == null) return '$field must be a whole number';
    if (n < min) return '$field must be at least $min';
    if (n > max) return '$field must be $max or less';
    return null;
  }

  /// Watched episodes must be between 0 and the total.
  static String? watchedEpisodes(String? value, String? totalText) {
    final base = positiveInt(value, 'Watched episodes', min: 0, max: 5000);
    if (base != null) return base;
    final total = int.tryParse(totalText?.trim() ?? '');
    if (total != null && int.parse(value!.trim()) > total) {
      return 'Cannot be more than total episodes ($total)';
    }
    return null;
  }

  static String? optionalMax(String? value, String field, int max) {
    if ((value ?? '').length > max) return '$field must be $max characters or fewer';
    return null;
  }

  static String? guestName(String value, List<String> existing) {
    final v = value.trim();
    if (v.isEmpty) return 'Enter a name';
    if (v.length > 50) return 'Name is too long';
    if (existing.any((g) => g.toLowerCase() == v.toLowerCase())) return '$v is already invited';
    if (existing.length >= 50) return 'Guest list is full (50)';
    return null;
  }
}
