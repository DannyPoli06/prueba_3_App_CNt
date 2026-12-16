import 'dart:async';

import 'package:cne_app_prueba3/core/tema_app.dart';
import 'package:cne_app_prueba3/data/sensors/fuentes_acelerometro.dart';
import 'package:cne_app_prueba3/domain/contracts.dart';
import 'package:cne_app_prueba3/domain/models.dart';
import 'package:cne_app_prueba3/presentation/controllers/andinista_controller.dart';
import 'package:cne_app_prueba3/presentation/controllers/chat_controller.dart';
import 'package:cne_app_prueba3/presentation/controllers/rescatista_controller.dart';
import 'package:cne_app_prueba3/presentation/pages/andinista_page.dart';
import 'package:cne_app_prueba3/presentation/pages/chat_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sensors_plus/sensors_plus.dart';

class _FakeAlertRepository implements AlertRepository {
  final List<FallAlert> creadas = [];
  final List<String> atendidas = [];
  final StreamController<FallAlert> _stream =
      StreamController<FallAlert>.broadcast();

  @override
  Future<FallAlert> createFallAlert({
    required SensorOrigin sensorOrigin,
    required double peakAccelerationMs2,
    double? latitude,
    double? longitude,
    String? message,
  }) async {
    final alerta = FallAlert(
      id: 'alerta-${creadas.length + 1}',
      status: FallAlertStatus.active,
      sensorOrigin: sensorOrigin,
      peakAccelerationMs2: peakAccelerationMs2,
      latitude: latitude,
      longitude: longitude,
      message: message ?? 'Posible caída sin respuesta',
      createdAt: DateTime.now(),
    );
    creadas.add(alerta);
    _stream.add(alerta);
    return alerta;
  }

  @override
  Future<List<FallAlert>> fetchActiveAlerts() async =>
      creadas.where((a) => a.status == FallAlertStatus.active).toList();

  @override
  Future<void> acknowledgeAlert(String alertId) async {
    atendidas.add(alertId);
  }

  @override
  Stream<FallAlert> watchAlerts() => _stream.stream;

  @override
  void dispose() {
    _stream.close();
  }
}

class _FakeLocationRepository implements LocationRepository {
  _FakeLocationRepository({required this.permisoARetornar});

  LocationPermissionResult permisoARetornar;
  final List<ClimberLocation> guardadas = [];
  final StreamController<ClimberLocation> _stream =
      StreamController<ClimberLocation>.broadcast();
  int _contador = 0;

  @override
  Future<LocationPermissionResult> ensurePermission() async => permisoARetornar;

  @override
  Future<ClimberLocation?> getCurrentDeviceLocation() async {
    _contador += 1;
    return ClimberLocation(
      latitude: -1.4693 + (_contador * 0.0002),
      longitude: -78.8170 + (_contador * 0.0001),
      altitude: 4850.0 + _contador * 5,
      accuracyMeters: 4.0,
      recordedAt: DateTime.now(),
    );
  }

  @override
  Future<void> openAppSettings() async {}

  @override
  Future<void> openLocationSettings() async {}

  @override
  Future<ClimberLocation> saveLocation(ClimberLocation location) async {
    final guardada = ClimberLocation(
      id: 'loc-${guardadas.length + 1}',
      latitude: location.latitude,
      longitude: location.longitude,
      altitude: location.altitude,
      accuracyMeters: location.accuracyMeters,
      recordedAt: location.recordedAt,
    );
    guardadas.add(guardada);
    _stream.add(guardada);
    return guardada;
  }

  @override
  Future<List<ClimberLocation>> fetchRecentLocations({int limit = 50}) async =>
      List.unmodifiable(guardadas);

  @override
  Stream<ClimberLocation> watchLiveLocations() => _stream.stream;

  @override
  void dispose() {
    _stream.close();
  }
}

class _FakeWeatherRepository implements WeatherRepository {
  int llamadas = 0;

  @override
  Future<WeatherSnapshot> fetchWeather({
    required double latitude,
    required double longitude,
  }) async {
    llamadas += 1;
    return WeatherSnapshot(
      temperatureC: 2.5,
      windSpeedKmh: 28.4,
      weatherCode: 3,
      description: 'Nublado',
      latitude: latitude,
      longitude: longitude,
      fetchedAt: DateTime.now(),
    );
  }

  @override
  void dispose() {}
}

class _FakeChatRepository implements ChatRepository {
  final List<ChatMessage> historial = [];
  final StreamController<ChatMessage> _stream =
      StreamController<ChatMessage>.broadcast();

  @override
  Future<List<ChatMessage>> fetchHistory() async =>
      List.unmodifiable(historial);

  @override
  Future<ChatMessage> sendMessage({
    required MessageSenderRole senderRole,
    required String senderName,
    required String content,
  }) async {
    final msg = ChatMessage(
      id: 'msg-${historial.length + 1}',
      senderRole: senderRole,
      senderName: senderName,
      content: content,
      createdAt: DateTime.now(),
    );
    historial.add(msg);
    _stream.add(msg);
    return msg;
  }

  @override
  Stream<ChatMessage> watchNewMessages() => _stream.stream;

  @override
  void dispose() {
    _stream.close();
  }
}

class _FakeAlarmActuator implements AlarmActuator {
  int vecesIniciada = 0;
  int vecesDetenida = 0;
  int pulsosVibracion = 0;

  @override
  Future<void> startEmergencyAlarm() async {
    vecesIniciada += 1;
  }

  @override
  Future<void> stopEmergencyAlarm() async {
    vecesDetenida += 1;
  }

  @override
  Future<void> vibratePulse({int durationMs = 250}) async {
    pulsosVibracion += 1;
  }

  @override
  Future<void> dispose() async {}
}

void main() {
  group('Criterios de Aceptación Gherkin — Rescate Chimborazo', () {
    testWidgets(
      'Escenario 1 y 2: Lectura de sensor con pastilla REAL/SIMULADO y cambio de fuente externo',
      (tester) async {
        final streamReal = StreamController<AccelerometerEvent>.broadcast();
        final conmutable = AcelerometroConmutableSource(
          fuenteReal: AcelerometroRealSource(customStream: streamReal.stream),
        );
        final alertas = _FakeAlertRepository();
        final controller = AndinistaController(
          fuenteAcelerometro: conmutable,
          repositorioAlertas: alertas,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: TemaApp.claro,
            home: AndinistaPage(
              controller: controller,
              controlSimulador: conmutable,
            ),
          ),
        );
        await tester.pump();

        // Pastilla inicial muestra SENSOR REAL
        expect(find.text('SENSOR REAL'), findsOneWidget);

        // Emisión del sensor real actualiza la lectura en pantalla
        streamReal.add(AccelerometerEvent(0.0, 0.0, 9.81, DateTime.now()));
        streamReal.add(AccelerometerEvent(3.0, 2.0, 11.0, DateTime.now()));
        await tester.pump();
        expect(controller.ultimaMuestra.origin, SensorOrigin.real);

        // Al activar el interruptor del simulador (cambio fuera de la pantalla),
        // la pastilla cambia a MODO SIMULADO y el deslizador actualiza la lectura
        final switchFinder = find.byType(SwitchListTile);
        await tester.dragUntilVisible(
          switchFinder,
          find.byType(ListView),
          const Offset(0, -250),
        );
        await tester.pump();
        await tester.tap(switchFinder);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.text('MODO SIMULADO'), findsOneWidget);

        conmutable.setSimulatedAcceleration(14.5);
        await tester.pump();
        await tester.pump();
        expect(find.text('14.5'), findsOneWidget);

        await tester.pumpWidget(const SizedBox());
        controller.dispose();
        conmutable.dispose();
        unawaited(streamReal.close());
        alertas.dispose();
      },
    );

    testWidgets(
      'Escenario 3: Posible caída activa 20s de gracia y "Estoy bien" cancela alerta y escribe mensaje de sistema en chat',
      (tester) async {
        final streamReal = StreamController<AccelerometerEvent>.broadcast();
        final conmutable = AcelerometroConmutableSource(
          fuenteReal: AcelerometroRealSource(customStream: streamReal.stream),
        );
        final alertas = _FakeAlertRepository();
        final chat = _FakeChatRepository();
        final controller = AndinistaController(
          fuenteAcelerometro: conmutable,
          repositorioAlertas: alertas,
          repositorioChat: chat,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: TemaApp.claro,
            home: AndinistaPage(
              controller: controller,
              controlSimulador: conmutable,
            ),
          ),
        );
        await tester.pump();

        // Pasar a modo simulado e inyectar lectura superior al umbral (>= 20 m/s²)
        unawaited(conmutable.setOrigin(SensorOrigin.simulated));
        await tester.pump();
        await tester.pump();
        conmutable.setSimulatedAcceleration(27.0);
        await tester.pump();
        await tester.pump();

        // Debe entrar a tiempo de gracia de 20s SIN emitir alerta aún
        expect(controller.estadoCaida, EstadoCaidaAndinista.gracia20s);
        expect(controller.segundosRestantes, 20);
        expect(find.text('¿ESTÁS BIEN?'), findsOneWidget);
        expect(find.text('ESTOY BIEN (Cancelar alerta)'), findsOneWidget);
        expect(alertas.creadas, isEmpty);

        // El andinista toca "ESTOY BIEN"
        await tester.tap(find.text('ESTOY BIEN (Cancelar alerta)'));
        await tester.pump();

        // NO se avisa al rescatista y aparece mensaje del sistema en el chat
        expect(controller.estadoCaida, EstadoCaidaAndinista.monitoreando);
        expect(alertas.creadas, isEmpty);
        expect(chat.historial.length, 1);
        expect(chat.historial.first.isSystem, isTrue);
        expect(chat.historial.first.content, contains('confirmó que está bien'));

        await tester.pumpWidget(const SizedBox());
        controller.dispose();
        conmutable.dispose();
        unawaited(streamReal.close());
        alertas.dispose();
        chat.dispose();
      },
    );

    test(
      'Escenario 4: Sin respuesta del andinista emite alerta y activa alarma sonora en el Rescatista',
      () async {
        final streamReal = StreamController<AccelerometerEvent>.broadcast();
        final conmutable = AcelerometroConmutableSource(
          fuenteReal: AcelerometroRealSource(customStream: streamReal.stream),
        );
        final alertas = _FakeAlertRepository();
        final ubicaciones = _FakeLocationRepository(
          permisoARetornar: const LocationPermissionResult(
            state: LocationPermissionState.granted,
          ),
        );
        final clima = _FakeWeatherRepository();
        final chat = _FakeChatRepository();
        final alarmaRescatista = _FakeAlarmActuator();

        final andinista = AndinistaController(
          fuenteAcelerometro: conmutable,
          repositorioAlertas: alertas,
          repositorioUbicacion: ubicaciones,
          repositorioChat: chat,
          duracionGraciaSegundos: 1,
        );
        final rescatista = RescatistaController(
          repositorioUbicacion: ubicaciones,
          repositorioClima: clima,
          repositorioAlertas: alertas,
          actuadorAlarma: alarmaRescatista,
        );

        await rescatista.iniciar();
        await andinista.iniciar();
        await conmutable.setOrigin(SensorOrigin.simulated);

        // Dispara caída y no responde
        conmutable.setSimulatedAcceleration(29.5);
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(andinista.estadoCaida, EstadoCaidaAndinista.gracia20s);

        // Esperar a que venza la cuenta regresiva
        await Future<void>.delayed(const Duration(milliseconds: 1200));

        expect(andinista.estadoCaida, EstadoCaidaAndinista.alertaEnviada);
        expect(alertas.creadas.length, 1);
        expect(rescatista.alertaActiva, isNotNull);
        expect(alarmaRescatista.vecesIniciada, 1);

        // Rescatista atiende y silencia la alarma
        await rescatista.atenderYSilenciarAlerta();
        expect(rescatista.alertaActiva, isNull);
        expect(alarmaRescatista.vecesDetenida, greaterThanOrEqualTo(1));
        expect(alertas.atendidas, contains(alertas.creadas.first.id));

        andinista.dispose();
        rescatista.dispose();
        conmutable.dispose();
        unawaited(streamReal.close());
        alertas.dispose();
        ubicaciones.dispose();
        clima.dispose();
        chat.dispose();
      },
    );

    testWidgets(
      'Escenario 5: Permiso GPS denegado muestra explicación de seguridad sin cerrar la app, y concedido guarda periódicamente',
      (tester) async {
        final streamReal = StreamController<AccelerometerEvent>.broadcast();
        final conmutable = AcelerometroConmutableSource(
          fuenteReal: AcelerometroRealSource(customStream: streamReal.stream),
        );
        final alertas = _FakeAlertRepository();
        final ubicaciones = _FakeLocationRepository(
          permisoARetornar: const LocationPermissionResult(
            state: LocationPermissionState.denied,
            message:
                'Tu ubicación es fundamental para tu seguridad en el ascenso al Chimborazo.',
          ),
        );
        final controller = AndinistaController(
          fuenteAcelerometro: conmutable,
          repositorioAlertas: alertas,
          repositorioUbicacion: ubicaciones,
          intervaloUbicacion: const Duration(milliseconds: 80),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: TemaApp.claro,
            home: AndinistaPage(
              controller: controller,
              controlSimulador: conmutable,
            ),
          ),
        );
        await tester.pump();

        // Denegado: muestra mensaje de seguridad y la app sigue abierta y estable
        await controller.iniciarTramo();
        await tester.pump();
        expect(find.text('¿Por qué necesitamos tu ubicación?'), findsOneWidget);
        expect(find.textContaining('seguridad'), findsWidgets);
        expect(controller.compartiendoUbicacion, isFalse);

        // Concedido: guarda ubicación inicial y continúa guardando periódicamente
        ubicaciones.permisoARetornar = const LocationPermissionResult(
          state: LocationPermissionState.granted,
        );
        await controller.iniciarTramo();
        await tester.pump(const Duration(milliseconds: 200));

        expect(controller.compartiendoUbicacion, isTrue);
        expect(ubicaciones.guardadas.length, greaterThanOrEqualTo(2));

        await tester.pumpWidget(const SizedBox());
        controller.dispose();
        conmutable.dispose();
        unawaited(streamReal.close());
        alertas.dispose();
        ubicaciones.dispose();
      },
    );

    testWidgets(
      'Escenario 6: Chat persistente en vivo mantiene historial en orden y distingue remitentes',
      (tester) async {
        final chatRepo = _FakeChatRepository();
        await chatRepo.sendMessage(
          senderRole: MessageSenderRole.rescatista,
          senderName: 'Rescatista · Refugio Chimborazo',
          content: 'Bienvenido al tramo, reporta al llegar al km 2.',
        );
        await chatRepo.sendMessage(
          senderRole: MessageSenderRole.system,
          senderName: 'Sistema de Seguridad',
          content: 'El andinista confirmó que está bien.',
        );

        final chatAndinista = ChatController(
          repositorioChat: chatRepo,
          rolActual: UserRole.andinista,
        );
        await chatAndinista.iniciar();

        await tester.pumpWidget(
          MaterialApp(
            theme: TemaApp.claro,
            home: Scaffold(body: ChatPage(controller: chatAndinista)),
          ),
        );
        await tester.pumpAndSettle();

        // Verifica que carga el historial previo sin borrarse
        expect(
          find.text('Bienvenido al tramo, reporta al llegar al km 2.'),
          findsOneWidget,
        );
        expect(
          find.text('El andinista confirmó que está bien.'),
          findsOneWidget,
        );

        // Envía un mensaje nuevo en vivo
        await chatAndinista.enviarMensaje('Subiendo sin novedad hacia Carrel.');
        await tester.pumpAndSettle();
        expect(
          find.text('Subiendo sin novedad hacia Carrel.'),
          findsOneWidget,
        );
        expect(chatAndinista.mensajes.length, 3);

        chatAndinista.dispose();
        chatRepo.dispose();
      },
    );
  });
}
