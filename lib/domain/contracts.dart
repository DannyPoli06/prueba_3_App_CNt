import 'models.dart';

/// Fuente unificada de lecturas del acelerómetro.
/// La pantalla y el controlador solo conocen este contrato, nunca si es real o simulado.
abstract class AccelerometerSource {
  Stream<SensorSample> get samples;
  SensorSample get latestSample;
  Future<void> start();
  Future<void> stop();
  void dispose();
}

/// Control externo para el modo de defensa/simulación.
/// Opera fuera de la lógica de lectura de la pantalla principal.
abstract class SensorSimulatorControl {
  SensorOrigin get currentOrigin;
  bool get isSimulated;
  double get simulatedAccelerationMs2;
  Stream<SensorOrigin> get originChanges;

  Future<void> setOrigin(SensorOrigin origin);
  void setSimulatedAcceleration(double netAccelerationMs2);
  Future<void> triggerSimulatedFall();
}

abstract class LocationRepository {
  Future<LocationPermissionResult> ensurePermission();
  Future<ClimberLocation?> getCurrentDeviceLocation();
  Future<void> openAppSettings();
  Future<void> openLocationSettings();

  Future<ClimberLocation> saveLocation(ClimberLocation location);
  Future<List<ClimberLocation>> fetchRecentLocations({int limit = 50});
  Stream<ClimberLocation> watchLiveLocations();
  void dispose();
}

abstract class AlertRepository {
  Future<FallAlert> createFallAlert({
    required SensorOrigin sensorOrigin,
    required double peakAccelerationMs2,
    double? latitude,
    double? longitude,
    String? message,
  });

  Future<List<FallAlert>> fetchActiveAlerts();
  Future<void> acknowledgeAlert(String alertId);
  Stream<FallAlert> watchAlerts();
  void dispose();
}

abstract class WeatherRepository {
  Future<WeatherSnapshot> fetchWeather({
    required double latitude,
    required double longitude,
  });
  void dispose();
}

abstract class ChatRepository {
  Future<List<ChatMessage>> fetchHistory();
  Future<ChatMessage> sendMessage({
    required MessageSenderRole senderRole,
    required String senderName,
    required String content,
  });
  Stream<ChatMessage> watchNewMessages();
  void dispose();
}

abstract class AlarmActuator {
  Future<void> startEmergencyAlarm();
  Future<void> stopEmergencyAlarm();
  Future<void> vibratePulse({int durationMs = 250});
  Future<void> dispose();
}