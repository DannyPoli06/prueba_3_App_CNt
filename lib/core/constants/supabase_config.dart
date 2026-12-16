class SupabaseConfig {
  SupabaseConfig._();

  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://wuuexllwsoiufgutyqyk.supabase.co',
  );

  static const String anonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_PGGgyRErRb911t3XvWUDmA_BpvrKNw8',
  );

  static const String locationsTable = 'chimborazo_locations';
  static const String fallAlertsTable = 'chimborazo_fall_alerts';
  static const String chatMessagesTable = 'chimborazo_chat_messages';

  static bool get isConfigured =>
      url.isNotEmpty &&
      anonKey.isNotEmpty &&
      anonKey != 'sb_publishable_PGGgyRErRb911t3XvWUDmA_BpvrKNw8';
}