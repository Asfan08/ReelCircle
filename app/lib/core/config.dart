/// App-wide configuration.
///
/// The API address is passed in at build time so the same code works against a
/// local server and the deployed one:
///   flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000
///   flutter build apk --release --dart-define=API_BASE_URL=https://reel-circle-ivory.vercel.app
class AppConfig {
  AppConfig._();

  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    // 10.0.2.2 is the Android emulator's alias for the computer's localhost.
    defaultValue: 'http://10.0.2.2:3000',
  );

  static const Duration requestTimeout = Duration(seconds: 15);

  /// How long to wait after a local change before syncing, so quick edits are batched.
  static const Duration syncDebounce = Duration(milliseconds: 800);
}
