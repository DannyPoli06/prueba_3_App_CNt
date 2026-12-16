enum UserRole {
  andinista,
  rescatista;

  String get code => name;

  String get title => switch (this) {
    UserRole.andinista => 'Andinista',
    UserRole.rescatista => 'Rescatista',
  };

  MessageSenderRole get asSenderRole => switch (this) {
    UserRole.andinista => MessageSenderRole.andinista,
    UserRole.rescatista => MessageSenderRole.rescatista,
  };
}

enum MessageSenderRole {
  andinista,
  rescatista,
  system;

  String get code => name;

  static MessageSenderRole fromCode(String? raw) {
    return switch (raw) {
      'andinista' => MessageSenderRole.andinista,
      'rescatista' => MessageSenderRole.rescatista,
      _ => MessageSenderRole.system,
    };
  }
}

enum SensorOrigin {
  real,
  simulated;

  String get code => name;

  String get badgeLabel => switch (this) {
    SensorOrigin.real => 'SENSOR REAL',
    SensorOrigin.simulated => 'MODO SIMULADO',
  };

  static SensorOrigin fromCode(String? raw) {
    return raw == 'simulated' ? SensorOrigin.simulated : SensorOrigin.real;
  }
}

class SensorSample {
  const SensorSample({
    required this.x,
    required this.y,
    required this.z,
    required this.totalMagnitudeMs2,
    required this.netAccelerationMs2,
    required this.origin,
    required this.timestamp,
    this.sensorAvailable = true,
    this.errorMessage,
  });

  factory SensorSample.initial({SensorOrigin origin = SensorOrigin.real}) {
    return SensorSample(
      x: 0.0,
      y: 0.0,
      z: 9.81,
      totalMagnitudeMs2: 9.81,
      netAccelerationMs2: 0.0,
      origin: origin,
      timestamp: DateTime.now(),
    );
  }

  final double x;
  final double y;
  final double z;
  final double totalMagnitudeMs2;
  final double netAccelerationMs2;
  final SensorOrigin origin;
  final DateTime timestamp;
  final bool sensorAvailable;
  final String? errorMessage;

  double get gForce => totalMagnitudeMs2 / 9.80665;
}

enum LocationPermissionState {
  unknown,
  granted,
  denied,
  deniedForever,
  serviceDisabled,
  error,
}

class LocationPermissionResult {
  const LocationPermissionResult({
    required this.state,
    this.message,
  });

  final LocationPermissionState state;
  final String? message;

  bool get isGranted => state == LocationPermissionState.granted;
}

class ClimberLocation {
  const ClimberLocation({
    this.id,
    required this.latitude,
    required this.longitude,
    this.altitude = 0.0,
    this.accuracyMeters = 0.0,
    required this.recordedAt,
  });

  factory ClimberLocation.fromMap(Map<String, dynamic> map) {
    return ClimberLocation(
      id: map['id']?.toString(),
      latitude: (map['latitude'] as num).toDouble(),
      longitude: (map['longitude'] as num).toDouble(),
      altitude: (map['altitude'] as num?)?.toDouble() ?? 0.0,
      accuracyMeters: (map['accuracy_m'] as num?)?.toDouble() ?? 0.0,
      recordedAt:
          DateTime.tryParse(map['recorded_at']?.toString() ?? '')?.toLocal() ??
          DateTime.now(),
    );
  }

  final String? id;
  final double latitude;
  final double longitude;
  final double altitude;
  final double accuracyMeters;
  final DateTime recordedAt;

  Map<String, dynamic> toInsertMap(String expeditionId) {
    return {
      'expedition_id': expeditionId,
      'role': 'andinista',
      'latitude': latitude,
      'longitude': longitude,
      'altitude': altitude,
      'accuracy_m': accuracyMeters,
      'recorded_at': recordedAt.toUtc().toIso8601String(),
    };
  }
}

enum FallAlertStatus {
  active,
  acknowledged,
  resolved;

  String get code => name;

  static FallAlertStatus fromCode(String? raw) {
    return switch (raw) {
      'acknowledged' => FallAlertStatus.acknowledged,
      'resolved' => FallAlertStatus.resolved,
      _ => FallAlertStatus.active,
    };
  }
}

class FallAlert {
  const FallAlert({
    required this.id,
    required this.status,
    required this.sensorOrigin,
    required this.peakAccelerationMs2,
    this.latitude,
    this.longitude,
    required this.message,
    required this.createdAt,
    this.acknowledgedAt,
  });

  factory FallAlert.fromMap(Map<String, dynamic> map) {
    return FallAlert(
      id: map['id'].toString(),
      status: FallAlertStatus.fromCode(map['status']?.toString()),
      sensorOrigin: SensorOrigin.fromCode(map['sensor_origin']?.toString()),
      peakAccelerationMs2:
          (map['peak_acceleration_ms2'] as num?)?.toDouble() ?? 0.0,
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      message:
          map['message']?.toString() ??
          'Posible caída sin respuesta en 20 segundos',
      createdAt:
          DateTime.tryParse(map['created_at']?.toString() ?? '')?.toLocal() ??
          DateTime.now(),
      acknowledgedAt: map['acknowledged_at'] != null
          ? DateTime.tryParse(map['acknowledged_at'].toString())?.toLocal()
          : null,
    );
  }

  final String id;
  final FallAlertStatus status;
  final SensorOrigin sensorOrigin;
  final double peakAccelerationMs2;
  final double? latitude;
  final double? longitude;
  final String message;
  final DateTime createdAt;
  final DateTime? acknowledgedAt;
}

class WeatherSnapshot {
  const WeatherSnapshot({
    required this.temperatureC,
    required this.windSpeedKmh,
    required this.weatherCode,
    required this.description,
    required this.latitude,
    required this.longitude,
    required this.fetchedAt,
  });

  final double temperatureC;
  final double windSpeedKmh;
  final int weatherCode;
  final String description;
  final double latitude;
  final double longitude;
  final DateTime fetchedAt;
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.senderRole,
    required this.senderName,
    required this.content,
    required this.createdAt,
  });

  factory ChatMessage.fromMap(Map<String, dynamic> map) {
    return ChatMessage(
      id: map['id'].toString(),
      senderRole: MessageSenderRole.fromCode(map['sender_role']?.toString()),
      senderName: map['sender_name']?.toString() ?? 'Sistema',
      content: map['content']?.toString() ?? '',
      createdAt:
          DateTime.tryParse(map['created_at']?.toString() ?? '')?.toLocal() ??
          DateTime.now(),
    );
  }

  final String id;
  final MessageSenderRole senderRole;
  final String senderName;
  final String content;
  final DateTime createdAt;

  bool get isSystem => senderRole == MessageSenderRole.system;
}