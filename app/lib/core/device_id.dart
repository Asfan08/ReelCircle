import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

/// Each install gets a random ID, created once and saved. It is sent to the API
/// in the X-Device-Id header so every user only sees their own data (no login).
class DeviceId {
  DeviceId._();

  static const _key = 'device_id';

  static Future<String> load(SharedPreferences prefs) async {
    final existing = prefs.getString(_key);
    if (existing != null) return existing;
    final created = const Uuid().v4();
    await prefs.setString(_key, created);
    return created;
  }
}
