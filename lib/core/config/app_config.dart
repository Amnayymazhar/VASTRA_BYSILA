/// App-wide labels and formatting values that should stay consistent.
class AppConfig {
  const AppConfig._();

  static const String appName = 'vastra';
  static const String studioTitle = 'Vastra Studio';
  static const String appTagline = 'Tailored & Printed to Order';
  static const String currencySymbol = '\$';
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://fpnlvxsbmlfmlkclijqx.supabase.co',
  );
  static const String supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_TZ4Jd7dW--th2vav_xM_bQ_ISL35Iv-',
  );
  static bool get hasSupabaseConfig =>
      supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;
}
