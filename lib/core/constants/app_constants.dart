class AppConstants {
  AppConstants._();

  /// Identificador quemado de la expedición activa (sin Supabase Auth).
  static const String expeditionId = 'chimborazo-ruta-1';

  /// Nombres quemados para los dos roles en la aplicación.
  static const String climberName = 'Andinista · Técnico CNT';
  static const String rescuerName = 'Rescatista · Refugio Chimborazo';
  static const String systemName = 'Sistema de Seguridad';

  /// Coordenadas reales de refugios en el volcán Chimborazo.
  static const double refugioCarrelLat = -1.4693;
  static const double refugioCarrelLng = -78.8170;
  static const double refugioCarrelAltitudeM = 4850.0;

  static const double refugioWhymperLat = -1.4648;
  static const double refugioWhymperLng = -78.8158;
  static const double refugioWhymperAltitudeM = 5042.0;

  /// Temporizadores de los criterios Gherkin.
  static const Duration locationSyncInterval = Duration(seconds: 15);
  static const int fallGraceSeconds = 20;

  /// Umbral de aceleración neta (m/s²) para detectar una posible caída.
  static const double fallNetAccelerationThresholdMs2 = 20.0;
  static const double simulatorMaxAccelerationMs2 = 35.0;

  /// User-Agent requerido por OpenStreetMap.
  static const String osmUserAgentPackageName = 'com.example.cne_app_prueba3';
}