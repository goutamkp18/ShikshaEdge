/// Environment-driven configuration for ShikshaEdge.
///
/// Supply overrides at build/run time via:
/// `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`
/// Never store or embed a Supabase `service_role` key in the mobile client.
class AppConfig {
  AppConfig._();

  static const String appName = 'SikshaEdge-Teacher';
  static const String appTagline = 'Offline-First Teacher & Admin Portal';

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://ckvjmsctfuzhykxxjqbh.supabase.co',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_EKnrIqc-Eh45NmtQtjHRpA_LEWg2Xkn',
  );

  static const String portalRedirectBaseUrl = String.fromEnvironment(
    'PORTAL_URL',
    defaultValue: 'https://shikshaedge.app',
  );

  static bool get isConfigured =>
      supabaseUrl.startsWith('https://') && supabaseAnonKey.isNotEmpty;
}
