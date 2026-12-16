import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/constants/app_constants.dart';
import '../../domain/contracts.dart';
import '../../domain/models.dart';

class RescatistaController extends ChangeNotifier {
  RescatistaController({
    required LocationRepository repositorioUbicacion,
    required WeatherRepository repositorioClima,
    required AlertRepository repositorioAlertas,
    AlarmActuator? actuadorAlarma,
  }) : _repositorioUbicacion = repositorioUbicacion,
       _repositorioClima = repositorioClima,
       _repositorioAlertas = repositorioAlertas,
       _actuadorAlarma = actuadorAlarma;

  final LocationRepository _repositorioUbicacion;
  final WeatherRepository _repositorioClima;
  final AlertRepository _repositorioAlertas;
  final AlarmActuator? _actuadorAlarma;

  StreamSubscription<ClimberLocation>? _subUbicaciones;
  StreamSubscription<FallAlert>? _subAlertas;

  final List<ClimberLocation> _recorrido = [];
  WeatherSnapshot? _climaActual;
  FallAlert? _alertaActiva;
  bool _cargandoMapa = false;
  bool _cargandoClima = false;
  bool _alarmaSonando = false;
  DateTime _ultimaConsultaClima = DateTime.fromMillisecondsSinceEpoch(0);
  String? _errorClima;
  String? _errorGeneral;
  bool _iniciado = false;
  bool _desechado = false;

  List<ClimberLocation> get recorrido => List.unmodifiable(_recorrido);
  ClimberLocation? get ubicacionActual =>
      _recorrido.isEmpty ? null : _recorrido.last;
  WeatherSnapshot? get climaActual => _climaActual;
  FallAlert? get alertaActiva => _alertaActiva;
  bool get cargandoMapa => _cargandoMapa;
  bool get cargandoClima => _cargandoClima;
  bool get alarmaSonando => _alarmaSonando;
  String? get errorClima => _errorClima;
  String? get errorGeneral => _errorGeneral;

  double get latitudReferencia =>
      ubicacionActual?.latitude ?? AppConstants.refugioCarrelLat;
  double get longitudReferencia =>
      ubicacionActual?.longitude ?? AppConstants.refugioCarrelLng;

  Future<void> iniciar() async {
    if (_iniciado || _desechado) return;
    _iniciado = true;
    _cargandoMapa = true;
    _notificarSeguro();

    _subUbicaciones = _repositorioUbicacion.watchLiveLocations().listen(
      _alRecibirUbicacionEnVivo,
    );
    _subAlertas = _repositorioAlertas.watchAlerts().listen(
      _alRecibirEventoAlerta,
    );

    try {
      final historial = await _repositorioUbicacion.fetchRecentLocations();
      if (_desechado) return;
      _recorrido
        ..clear()
        ..addAll(historial);
      _errorGeneral = null;
    } catch (error) {
      _errorGeneral = 'No se pudo cargar el recorrido inicial: $error';
    } finally {
      _cargandoMapa = false;
      _notificarSeguro();
    }

    await actualizarClima(forzar: true);

    try {
      final alertas = await _repositorioAlertas.fetchActiveAlerts();
      if (!_desechado && alertas.isNotEmpty) {
        await _activarAlerta(alertas.first);
      }
    } catch (_) {}
  }

  void _alRecibirUbicacionEnVivo(ClimberLocation nuevaUbicacion) {
    if (_desechado) return;
    final yaExiste =
        nuevaUbicacion.id != null &&
        _recorrido.any((item) => item.id == nuevaUbicacion.id);
    if (!yaExiste) {
      _recorrido.add(nuevaUbicacion);
      if (_recorrido.length > 100) {
        _recorrido.removeAt(0);
      }
    }
    _notificarSeguro();
    actualizarClima();
  }

  Future<void> actualizarClima({bool forzar = false}) async {
    if (_desechado || _cargandoClima) return;
    final ahora = DateTime.now();
    if (!forzar &&
        _climaActual != null &&
        ahora.difference(_ultimaConsultaClima).inSeconds < 12) {
      return;
    }

    _cargandoClima = true;
    _errorClima = null;
    _notificarSeguro();

    try {
      final snapshot = await _repositorioClima.fetchWeather(
        latitude: latitudReferencia,
        longitude: longitudReferencia,
      );
      if (_desechado) return;
      _climaActual = snapshot;
      _ultimaConsultaClima = DateTime.now();
    } catch (error) {
      _errorClima = 'Clima temporalmente no disponible: $error';
    } finally {
      _cargandoClima = false;
      _notificarSeguro();
    }
  }

  void _alRecibirEventoAlerta(FallAlert alerta) {
    if (_desechado) return;
    if (alerta.status == FallAlertStatus.active) {
      _activarAlerta(alerta);
    } else if (_alertaActiva?.id == alerta.id) {
      _detenerAlertaLocal();
    }
  }

  Future<void> _activarAlerta(FallAlert alerta) async {
    _alertaActiva = alerta;
    _alarmaSonando = true;
    _notificarSeguro();
    await _actuadorAlarma?.startEmergencyAlarm();
  }

  Future<void> atenderYSilenciarAlerta() async {
    final alerta = _alertaActiva;
    await _detenerAlertaLocal();
    if (alerta != null) {
      try {
        await _repositorioAlertas.acknowledgeAlert(alerta.id);
      } catch (error) {
        _errorGeneral = 'No se pudo marcar la alerta como atendida: $error';
        _notificarSeguro();
      }
    }
  }

  Future<void> _detenerAlertaLocal() async {
    _alertaActiva = null;
    _alarmaSonando = false;
    await _actuadorAlarma?.stopEmergencyAlarm();
    _notificarSeguro();
  }

  void _notificarSeguro() {
    if (!_desechado) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _desechado = true;
    _subUbicaciones?.cancel();
    _subAlertas?.cancel();
    _actuadorAlarma?.stopEmergencyAlarm();
    super.dispose();
  }
}