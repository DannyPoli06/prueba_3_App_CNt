import 'dart:async';
import 'dart:math' as math;

import 'package:sensors_plus/sensors_plus.dart';

import '../../domain/contracts.dart';
import '../../domain/models.dart';

/// Filtro pasa-altos EMA (mismo enfoque probado de tu proyecto anterior)
/// para separar la gravedad y medir la aceleración neta del impacto.
class FiltroPasaAltosEma {
  FiltroPasaAltosEma({this.alpha = 0.8});

  final double alpha;
  bool _inicializado = false;
  double _gx = 0.0;
  double _gy = 0.0;
  double _gz = 0.0;

  double filtrar(double x, double y, double z) {
    if (!_inicializado) {
      _gx = x;
      _gy = y;
      _gz = z;
      _inicializado = true;
      return 0.0;
    }

    final beta = 1.0 - alpha;
    _gx = alpha * _gx + beta * x;
    _gy = alpha * _gy + beta * y;
    _gz = alpha * _gz + beta * z;

    final ax = x - _gx;
    final ay = y - _gy;
    final az = z - _gz;
    return math.sqrt(ax * ax + ay * ay + az * az);
  }

  void reiniciar() {
    _inicializado = false;
    _gx = 0.0;
    _gy = 0.0;
    _gz = 0.0;
  }
}

/// Fuente REAL conectada al acelerómetro físico mediante sensors_plus.
class AcelerometroRealSource implements AccelerometerSource {
  AcelerometroRealSource({this._customStream});

  final Stream<AccelerometerEvent>? _customStream;
  final FiltroPasaAltosEma _filtro = FiltroPasaAltosEma();
  final StreamController<SensorSample> _controller =
      StreamController<SensorSample>.broadcast();

  StreamSubscription<AccelerometerEvent>? _sub;
  SensorSample _ultimaMuestra = SensorSample.initial(origin: SensorOrigin.real);
  bool _activo = false;
  bool _desechado = false;

  @override
  Stream<SensorSample> get samples => _controller.stream;

  @override
  SensorSample get latestSample => _ultimaMuestra;

  @override
  Future<void> start() async {
    if (_activo || _desechado) return;
    _activo = true;
    _filtro.reiniciar();

    try {
      final stream =
          _customStream ??
          accelerometerEventStream(samplingPeriod: SensorInterval.uiInterval);
      _sub = stream.listen(
        (evento) {
          final magnitudTotal = math.sqrt(
            evento.x * evento.x + evento.y * evento.y + evento.z * evento.z,
          );
          final aceleracionNeta = _filtro.filtrar(evento.x, evento.y, evento.z);
          _emitir(
            SensorSample(
              x: evento.x,
              y: evento.y,
              z: evento.z,
              totalMagnitudeMs2: magnitudTotal,
              netAccelerationMs2: aceleracionNeta,
              origin: SensorOrigin.real,
              timestamp: DateTime.now(),
              sensorAvailable: true,
            ),
          );
        },
        onError: (Object error) {
          _emitir(
            SensorSample(
              x: 0,
              y: 0,
              z: 9.81,
              totalMagnitudeMs2: 9.81,
              netAccelerationMs2: 0,
              origin: SensorOrigin.real,
              timestamp: DateTime.now(),
              sensorAvailable: false,
              errorMessage: 'Error en acelerómetro físico: $error',
            ),
          );
        },
      );
    } catch (error) {
      _emitir(
        SensorSample(
          x: 0,
          y: 0,
          z: 9.81,
          totalMagnitudeMs2: 9.81,
          netAccelerationMs2: 0,
          origin: SensorOrigin.real,
          timestamp: DateTime.now(),
          sensorAvailable: false,
          errorMessage: 'Acelerómetro físico no disponible: $error',
        ),
      );
    }
  }

  @override
  Future<void> stop() async {
    _activo = false;
    await _sub?.cancel();
    _sub = null;
  }

  @override
  void dispose() {
    _desechado = true;
    _sub?.cancel();
    _controller.close();
  }

  void _emitir(SensorSample muestra) {
    _ultimaMuestra = muestra;
    if (!_desechado && !_controller.isClosed) {
      _controller.add(muestra);
    }
  }
}

/// Fuente SIMULADA para validar el día de la defensa con deslizador y botón de caída.
class AcelerometroSimuladoSource implements AccelerometerSource {
  final StreamController<SensorSample> _controller =
      StreamController<SensorSample>.broadcast();

  Timer? _timerEmision;
  double _valorDeslizadorMs2 = 1.2;
  bool _enSecuenciaCaida = false;
  bool _activo = false;
  bool _desechado = false;
  SensorSample _ultimaMuestra = SensorSample.initial(
    origin: SensorOrigin.simulated,
  );

  double get valorDeslizadorMs2 => _valorDeslizadorMs2;

  @override
  Stream<SensorSample> get samples => _controller.stream;

  @override
  SensorSample get latestSample => _ultimaMuestra;

  @override
  Future<void> start() {
    if (_activo || _desechado) return Future<void>.value();
    _activo = true;
    _emitirValor(_valorDeslizadorMs2);
    _timerEmision = Timer.periodic(const Duration(milliseconds: 220), (_) {
      if (!_enSecuenciaCaida && _activo) {
        _emitirValor(_valorDeslizadorMs2);
      }
    });
    return Future<void>.value();
  }

  @override
  Future<void> stop() async {
    _activo = false;
    _timerEmision?.cancel();
    _timerEmision = null;
  }

  void actualizarDeslizador(double aceleracionNetaMs2) {
    _valorDeslizadorMs2 = aceleracionNetaMs2.clamp(0.0, 35.0);
    if (_activo && !_enSecuenciaCaida) {
      _emitirValor(_valorDeslizadorMs2);
    }
  }

  /// Produce el evento completo de caída: caída libre breve -> impacto fuerte -> reposo.
  Future<void> simularCaidaCompleta() async {
    if (_desechado) return;
    _enSecuenciaCaida = true;
    try {
      // 1. Caída libre momentánea
      _emitir(
        SensorSample(
          x: 0.4,
          y: 0.3,
          z: 1.5,
          totalMagnitudeMs2: 1.6,
          netAccelerationMs2: 8.2,
          origin: SensorOrigin.simulated,
          timestamp: DateTime.now(),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 220));
      if (_desechado) return;

      // 2. Impacto fuerte (> umbral 20.0 m/s²) que dispara exactamente el mismo flujo real
      _emitir(
        SensorSample(
          x: 18.4,
          y: 15.2,
          z: 21.8,
          totalMagnitudeMs2: 32.3,
          netAccelerationMs2: 29.5,
          origin: SensorOrigin.simulated,
          timestamp: DateTime.now(),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 450));
      if (_desechado) return;

      // 3. Regreso al nivel actual del deslizador
      _emitirValor(_valorDeslizadorMs2);
    } finally {
      _enSecuenciaCaida = false;
    }
  }

  @override
  void dispose() {
    _desechado = true;
    _timerEmision?.cancel();
    _controller.close();
  }

  void _emitirValor(double netaMs2) {
    final magnitud = math.sqrt(9.81 * 9.81 + netaMs2 * netaMs2);
    _emitir(
      SensorSample(
        x: netaMs2 * 0.65,
        y: netaMs2 * 0.45,
        z: 9.81,
        totalMagnitudeMs2: magnitud,
        netAccelerationMs2: netaMs2,
        origin: SensorOrigin.simulated,
        timestamp: DateTime.now(),
      ),
    );
  }

  void _emitir(SensorSample muestra) {
    _ultimaMuestra = muestra;
    if (!_desechado && !_controller.isClosed) {
      _controller.add(muestra);
    }
  }
}

/// CONMUTADOR EXTERNO (vive fuera de la pantalla).
/// Cambia entre sensor real y simulado manteniendo un único Stream para la UI y el controlador.
class AcelerometroConmutableSource
    implements AccelerometerSource, SensorSimulatorControl {
  AcelerometroConmutableSource({
    AcelerometroRealSource? fuenteReal,
    AcelerometroSimuladoSource? fuenteSimulada,
    SensorOrigin origenInicial = SensorOrigin.real,
  }) : _fuenteReal = fuenteReal ?? AcelerometroRealSource(),
       _fuenteSimulada = fuenteSimulada ?? AcelerometroSimuladoSource(),
       _origenActual = origenInicial {
    _ultimaMuestra = _fuenteActiva.latestSample;
  }

  final AcelerometroRealSource _fuenteReal;
  final AcelerometroSimuladoSource _fuenteSimulada;

  final StreamController<SensorSample> _muestrasController =
      StreamController<SensorSample>.broadcast();
  final StreamController<SensorOrigin> _origenController =
      StreamController<SensorOrigin>.broadcast();

  SensorOrigin _origenActual;
  SensorSample _ultimaMuestra = SensorSample.initial();
  StreamSubscription<SensorSample>? _subActiva;
  bool _iniciado = false;
  bool _desechado = false;

  AccelerometerSource get _fuenteActiva =>
      _origenActual == SensorOrigin.real ? _fuenteReal : _fuenteSimulada;

  @override
  Stream<SensorSample> get samples => _muestrasController.stream;

  @override
  SensorSample get latestSample => _ultimaMuestra;

  @override
  SensorOrigin get currentOrigin => _origenActual;

  @override
  bool get isSimulated => _origenActual == SensorOrigin.simulated;

  @override
  double get simulatedAccelerationMs2 => _fuenteSimulada.valorDeslizadorMs2;

  @override
  Stream<SensorOrigin> get originChanges => _origenController.stream;

  @override
  Future<void> start() async {
    if (_iniciado || _desechado) return;
    _iniciado = true;
    await _conectarFuenteActiva();
  }

  @override
  Future<void> stop() async {
    _iniciado = false;
    await _subActiva?.cancel();
    _subActiva = null;
    await _fuenteReal.stop();
    await _fuenteSimulada.stop();
  }

  @override
  Future<void> setOrigin(SensorOrigin origin) async {
    if (_desechado || _origenActual == origin) return;

    final subAnterior = _subActiva;
    _subActiva = null;
    final fuenteAnterior = _fuenteActiva;

    _origenActual = origin;
    if (!_origenController.isClosed) {
      _origenController.add(_origenActual);
    }

    if (_iniciado) {
      _conectarFuenteActivaSincrono();
    } else {
      _emitirMuestra(SensorSample.initial(origin: _origenActual));
    }

    unawaited(subAnterior?.cancel());
    unawaited(fuenteAnterior.stop());
  }

  @override
  void setSimulatedAcceleration(double netAccelerationMs2) {
    _fuenteSimulada.actualizarDeslizador(netAccelerationMs2);
  }

  @override
  Future<void> triggerSimulatedFall() async {
    if (_desechado) return;
    if (_origenActual != SensorOrigin.simulated) {
      await setOrigin(SensorOrigin.simulated);
    }
    if (!_iniciado) {
      await start();
    }
    await _fuenteSimulada.simularCaidaCompleta();
  }

  Future<void> _conectarFuenteActiva() async {
    _conectarFuenteActivaSincrono();
  }

  void _conectarFuenteActivaSincrono() {
    final fuente = _fuenteActiva;
    _subActiva = fuente.samples.listen(_emitirMuestra);
    unawaited(fuente.start());
    _emitirMuestra(fuente.latestSample);
  }

  void _emitirMuestra(SensorSample muestra) {
    _ultimaMuestra = muestra;
    if (!_desechado && !_muestrasController.isClosed) {
      _muestrasController.add(muestra);
    }
  }

  @override
  void dispose() {
    _desechado = true;
    _subActiva?.cancel();
    _fuenteReal.dispose();
    _fuenteSimulada.dispose();
    _muestrasController.close();
    _origenController.close();
  }
}