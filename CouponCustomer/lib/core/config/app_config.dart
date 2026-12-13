// lib/core/config/app_config.dart

/// Environment-based configuration.
/// Keys are never hardcoded — they come from --dart-define at build time.
class AppConfig {
  final String appName;
  final String baseUrl;
  final String qrSecretKey;
  final String appVersion;
  final bool enableAnalytics;
  final bool enablePerformance;

  /// OneSignal App ID — same for dev and prod.
  /// Environment separation is handled via OneSignal segments & tags.
  ///
  /// This is a public identifier (not a secret). The fallback keeps push
  /// working when a build is produced without --dart-define.
  static const String defaultOneSignalAppId = 'c1aace53-f49e-4814-9292-9c23e92bbcbe';

  final String oneSignalAppId;

  const AppConfig({
    required this.appName,
    required this.baseUrl,
    required this.qrSecretKey,
    required this.appVersion,
    required this.enableAnalytics,
    required this.enablePerformance,
    required this.oneSignalAppId,
  });

  static AppConfig? _instance;

  static AppConfig get current {
    assert(_instance != null,
        'AppConfig.setup() must be called before accessing AppConfig.current');
    return _instance!;
  }

  static void setup(AppConfig config) => _instance = config;

  // ---------------------------------------------------------------------------
  // Flavors
  // ---------------------------------------------------------------------------

  factory AppConfig.prod() => const AppConfig(
        appName: 'Coupon360',
        baseUrl: String.fromEnvironment('BASE_URL'),
        qrSecretKey: String.fromEnvironment('QR_SECRET_KEY'),
        appVersion: '1.0.0',
        enableAnalytics: true,
        enablePerformance: true,
        oneSignalAppId: String.fromEnvironment(
          'ONE_SIGNAL_APP_ID',
          defaultValue: defaultOneSignalAppId,
        ),
      );

  /// Development flavor — points to local backend.
  /// Run with: flutter run (no extra flags needed)
  factory AppConfig.dev() => const AppConfig(
        appName: 'Coupon360',
        baseUrl: String.fromEnvironment('BASE_URL'),
        qrSecretKey: String.fromEnvironment('QR_SECRET_KEY'),
        appVersion: '1.0.0',
        enableAnalytics: true,
        enablePerformance: true,
        oneSignalAppId: String.fromEnvironment(
          'ONE_SIGNAL_APP_ID',
          defaultValue: defaultOneSignalAppId,
        ),
      );
}
