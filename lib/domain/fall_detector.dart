import 'models.dart';

/// Regla pura de dominio para detectar una posible caída.
/// Trata de manera idéntica las lecturas reales y las simuladas.
class FallDetector {
  const FallDetector({this.thresholdMs2 = 20.0});

  final double thresholdMs2;

  bool isFallDetected(SensorSample sample) {
    if (!sample.sensorAvailable) {
      return false;
    }
    return sample.netAccelerationMs2 >= thresholdMs2;
  }

  /// Intensidad normalizada (0.0 a 1.0) respecto al umbral para barras visuales.
  double progressToThreshold(SensorSample sample) {
    if (thresholdMs2 <= 0) {
      return 0.0;
    }
    return (sample.netAccelerationMs2 / thresholdMs2).clamp(0.0, 1.0);
  }
}