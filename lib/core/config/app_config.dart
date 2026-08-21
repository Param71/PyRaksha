/// Build-time configuration for PyRaksha.
///
/// Supply these values with `--dart-define` (or your CI/CD secret store). Do
/// not put private keys in this application: the Supabase publishable/anon key
/// is the only Supabase key that may be present in a client build.
class AppConfig {
  AppConfig._();

  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  static const backendApiUrl = String.fromEnvironment('BACKEND_API_URL');
  static const googleWebClientId =
      String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');
  static const authRedirectUrl = String.fromEnvironment('AUTH_REDIRECT_URL');

  static bool get hasSupabase =>
      supabaseUrl.startsWith('https://') && supabaseAnonKey.isNotEmpty;

  static bool get hasBackend => backendApiUrl.startsWith('https://');
}
