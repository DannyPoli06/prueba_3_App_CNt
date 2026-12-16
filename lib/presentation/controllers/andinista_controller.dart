import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/constants/app_constants.dart';
import '../../domain/contracts.dart';
import '../../domain/fall_detector.dart';
import '../../domain/models.dart';

enum EstadoCaidaAndinista {
  monitoreando,
  gracia20s,
  alertaEnviada,
}

class AndinistaController extends ChangeNotifier {
  AndinistaController({
    required AccelerometerSource fuenteAcelerometro,
    required AlertRepository repositorioAlertas,
    LocationRepository? repositorioUbicacion,
    FallDetector? detectorCaidas,
    ChatRepository? repositorioChat,
    AlarmActuator? actuadorAlarma,
    this.duracionGraciaSegundos = AppConstants.fallGraceSeconds,
    this.intervaloUbicacion = AppConstants.locationSyncInterval,
  }) : _fuenteAcelerometro = fuenteAcelerometro,
       _repositorioAlertas = repositorioAlertas,
       _repositorioUbicacion = repositorioUbicacion,
       _detectorCaidas =
           detectorCaidas ??
           const FallDetector(
             thresholdMs2: AppConstants.fallNetAccelerationThresholdMs2,
           ),
       _repositorioChat = repositorioChat,
       _actuadorAlarma = actuadorAlarma;

  final AccelerometerSource _fuenteAcelerometro;
  final AlertRepository _repositorioAlertas;
  final LocationRepository? _repositorioUbicacion;
  final FallDetector _detectorCaidas;
  final ChatRepository? _repositorioChat;
  final AlarmActuator? _actuadorAlarma;
  final int duracionGraciaSegundos;
  final Duration intervaloUbicacion;

  StreamSubscription<SensorSample>? _subSensor;
  Timer? _timerGracia;
  Timer? _timerUbicacion;

  SensorSample _ultimaMuestra = SensorSample.initial();
  EstadoCaidaAndinista _estadoCaida = EstadoCaidaAndinista.monitoreando;
  int _segundosRestantes = 0;
  double _picoAceleracionMs2 = 0.0;
  SensorOrigin _origenCaida = SensorOrigin.real;
  DateTime _ignorarCaidasHasta = DateTime.fromMillisecondsSinceEpoch(0);
  String? _mensajeAviso;
  String? _mensajeError;

  bool _compartiendoUbicacion = false;
  bool _enviandoUbicacion = false;
  LocationPermissionResult _estadoPermiso = const LocationPermissionResult(
    state: LocationPermissionState.unknown,
  );
  ClimberLocation? _ultimaUbicacion;
  int _puntosEnviados = 0;

  bool _iniciado = false;
  bool _desechado = false;

  SensorSample get ultimaMuestra => _ultimaMuestra;
  EstadoCaidaAndinista get estadoCaida => _estadoCaida;
  int get segundosRestantes => _segundosRestantes;
  double get picoAceleracionMs2 => _picoAceleracionMs2;
  SensorOrigin get origenCaida => _origenCaida;
  String? get mensajeAviso => _mensajeAviso;
  String? get mensajeError => _mensajeError;

  bool get compartiendoUbicacion => _compartiendoUbicacion;
  bool get enviandoUbicacion => _enviandoUbicacion;
  LocationPermissionResult get estadoPermiso => _estadoPermiso;
  ClimberLocation? get ultimaUbicacion => _ultimaUbicacion;
  int get puntosEnviados => _puntosEnviados;

  double get progresoUmbral =>
      _detectorCaidas.progressToThreshold(_ultimaMuestra);

  Future<void> iniciar() async {
    if (_iniciado || _desechado) return;
    _iniciado = true;
    _subSensor = _fuenteAcelerometro.samples.listen(_alRecibirMuestra);
    await _fuenteAcelerometro.start();
    _ultimaMuestra = _fuenteAcelerometro.latestSample;
    _notificarSeguro();
  }

  /// Inicia el tramo solicitando permiso GPS de forma segura y enviando ubicación cada 15s.
  Future<void> iniciarTramo() async {
    if (_desechado || _repositorioUbicacion == null) return;
    _mensajeError = null;

    final resultadoPermiso = await _repositorioUbicacion.ensurePermission();
    if (_desechado) return;

    _estadoPermiso = resultadoPermiso;
    if (!resultadoPermiso.isGranted) {
      _compartiendoUbicacion = false;
      _notificarSeguro();
      return;
    }

    _compartiendoUbicacion = true;
    _mensajeAviso =
        'Tramo iniciado. Compartiendo ubicación al rescatista cada ${intervaloUbicacion.inSeconds} segundos.';
    _notificarSeguro();

    await _capturarYGuardarUbicacion();
    _timerUbicacion?.cancel();
    _timerUbicacion = Timer.periodic(intervaloUbicacion, (_) {
      _capturarYGuardarUbicacion();
    });
  }

  void detenerTramo() {
    _timerUbicacion?.cancel();
    _timerUbicacion = null;
    _compartiendoUbicacion = false;
    _enviandoUbicacion = false;
    _mensajeAviso = 'Envío de ubicación detenido.';
    _notificarSeguro();
  }

  Future<void> abrirAjustesPermiso() async {
    if (_repositorioUbicacion == null) return;
    if (_estadoPermiso.state == LocationPermissionState.serviceDisabled) {
      await _repositorioUbicacion.openLocationSettings();
    } else {
      await _repositorioUbicacion.openAppSettings();
    }
  }

  Future<void> _capturarYGuardarUbicacion() async {
    if (_desechado || !_compartiendoUbicacion || _repositorioUbicacion == null) {
      return;
    }
    if (_enviandoUbicacion) return;

    _enviandoUbicacion = true;
    _notificarSeguro();

    try {
      final ubicacionActual = await _repositorioUbicacion
          .getCurrentDeviceLocation();
      if (_desechado) return;

      if (ubicacionActual == null) {
        _mensajeError =
            'Esperando señal GPS estable... Se reintentará en ${intervaloUbicacion.inSeconds} segundos.';
      } else {
        final guardada = await _repositorioUbicacion.saveLocation(
          ubicacionActual,
        );
        if (_desechado) return;
        _ultimaUbicacion = guardada;
        _puntosEnviados += 1;
        _mensajeError = null;
      }
    } catch (error) {
      _mensajeError =
          'No se pudo enviar la ubicación actual ($error). Se reintentará automáticamente.';
    } finally {
      _enviandoUbicacion = false;
      _notificarSeguro();
    }
  }

  void _alRecibirMuestra(SensorSample muestra) {
    if (_desechado) return;
    _ultimaMuestra = muestra;

    if (_estadoCaida == EstadoCaidaAndinista.monitoreando &&
        DateTime.now().isAfter(_ignorarCaidasHasta) &&
        _detectorCaidas.isFallDetected(muestra)) {
      _iniciarVentanaDeGracia(muestra);
      return;
    }

    _notificarSeguro();
  }

  void _iniciarVentanaDeGracia(SensorSample muestra) {
    _timerGracia?.cancel();
    _estadoCaida = EstadoCaidaAndinista.gracia20s;
    _segundosRestantes = duracionGraciaSegundos;
    _picoAceleracionMs2 = muestra.netAccelerationMs2;
    _origenCaida = muestra.origin;
    _mensajeAviso = null;
    _mensajeError = null;
    _actuadorAlarma?.vibratePulse(durationMs: 250);
    _notificarSeguro();

    _timerGracia = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_desechado) {
        timer.cancel();
        return;
      }
      _segundosRestantes -= 1;
      if (_segundosRestantes <= 0) {
        timer.cancel();
        _enviarAlertaPorSinRespuesta();
      } else {
        _actuadorAlarma?.vibratePulse(durationMs: 140);
        _notificarSeguro();
      }
    });
  }

  /// Criterio Gherkin: "EL ANDINISTA ESTÁ BIEN"
  Future<void> confirmarEstoyBien() async {
    if (_estadoCaida != EstadoCaidaAndinista.gracia20s || _desechado) return;
    _timerGracia?.cancel();
    _timerGracia = null;
    _segundosRestantes = 0;
    _estadoCaida = EstadoCaidaAndinista.monitoreando;
    _ignorarCaidasHasta = DateTime.now().add(const Duration(seconds: 3));
    _mensajeAviso =
        'Confirmaste que estás bien. No se envió ninguna alerta al rescatista.';
    _mensajeError = null;
    _notificarSeguro();

    if (_repositorioChat != null) {
      try {
        await _repositorioChat.sendMessage(
          senderRole: MessageSenderRole.system,
          senderName: AppConstants.systemName,
          content:
              'El andinista detectó un movimiento brusco (${_picoAceleracionMs2.toStringAsFixed(1)} m/s²), pero confirmó que está bien.',
        );
      } catch (error) {
        _mensajeError = 'No se pudo registrar el mensaje en el chat: $error';
        _notificarSeguro();
      }
    }
  }

  /// Criterio Gherkin: "SIN RESPUESTA EL ANDINISTA"
  Future<void> _enviarAlertaPorSinRespuesta() async {
    if (_desechado) return;
    _timerGracia?.cancel();
    _timerGracia = null;
    _segundosRestantes = 0;
    _estadoCaida = EstadoCaidaAndinista.alertaEnviada;
    _mensajeError = null;
    _notificarSeguro();

    try {
      await _repositorioAlertas.createFallAlert(
        sensorOrigin: _origenCaida,
        peakAccelerationMs2: _picoAceleracionMs2,
        latitude: _ultimaUbicacion?.latitude,
        longitude: _ultimaUbicacion?.longitude,
        message:
            'El andinista sufrió una posible caída (${_picoAceleracionMs2.toStringAsFixed(1)} m/s²) y no respondió en $duracionGraciaSegundos segundos.',
      );
      _mensajeAviso =
          'Se envió una alerta de emergencia al rescatista en el refugio.';

      if (_repositorioChat != null) {
        await _repositorioChat.sendMessage(
          senderRole: MessageSenderRole.system,
          senderName: AppConstants.systemName,
          content:
              'ALERTA DE CAÍDA: El andinista no respondió en $duracionGraciaSegundos segundos. Se notificó al rescatista.',
        );
      }
    } catch (error) {
      _mensajeError = 'Error al emitir alerta de emergencia: $error';
    }
    _notificarSeguro();
  }

  void reanudarMonitoreo() {
    _timerGracia?.cancel();
    _timerGracia = null;
    _estadoCaida = EstadoCaidaAndinista.monitoreando;
    _segundosRestantes = 0;
    _ignorarCaidasHasta = DateTime.now().add(const Duration(seconds: 2));
    _mensajeAviso = 'Monitoreo de caídas reanudado.';
    _mensajeError = null;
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
    _timerGracia?.cancel();
    _timerUbicacion?.cancel();
    _subSensor?.cancel();
    _fuenteAcelerometro.stop();
    super.dispose();
  }
}