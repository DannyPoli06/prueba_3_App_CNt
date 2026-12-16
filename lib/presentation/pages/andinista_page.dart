import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../../core/tema_app.dart';
import '../../domain/contracts.dart';
import '../controllers/andinista_controller.dart';
import '../widgets/panel_simulador_sensor.dart';
import '../widgets/pastilla_origen_sensor.dart';

class AndinistaPage extends StatefulWidget {
  const AndinistaPage({
    super.key,
    required this.controller,
    required this.controlSimulador,
  });

  final AndinistaController controller;
  final SensorSimulatorControl controlSimulador;

  @override
  State<AndinistaPage> createState() => _AndinistaPageState();
}

class _AndinistaPageState extends State<AndinistaPage> {
  @override
  void initState() {
    super.initState();
    widget.controller.iniciar();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final ctrl = widget.controller;
        final muestra = ctrl.ultimaMuestra;
        final enGracia = ctrl.estadoCaida == EstadoCaidaAndinista.gracia20s;
        final alertaEnviada =
            ctrl.estadoCaida == EstadoCaidaAndinista.alertaEnviada;

        return Stack(
          children: [
            Scaffold(
              appBar: AppBar(
                title: const Text('Andinista · Tramo'),
                actions: [
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: Center(
                      child: PastillaOrigenSensor(origen: muestra.origin),
                    ),
                  ),
                ],
              ),
              body: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (ctrl.mensajeAviso != null)
                    _BannerEstado(
                      texto: ctrl.mensajeAviso!,
                      esError: alertaEnviada,
                    ),
                  if (ctrl.mensajeError != null)
                    _BannerEstado(
                      texto: ctrl.mensajeError!,
                      esError: true,
                    ),
                  if (alertaEnviada)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: ColoresApp.primario,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: ctrl.reanudarMonitoreo,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Reanudar monitoreo normal'),
                      ),
                    ),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.monitor_heart,
                                color: ColoresApp.primario,
                              ),
                              const SizedBox(width: 8),
                              const Expanded(
                                child: Text(
                                  'Lectura del acelerómetro en vivo',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: ColoresApp.marino,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                muestra.netAccelerationMs2.toStringAsFixed(1),
                                style: TextStyle(
                                  fontSize: 42,
                                  fontWeight: FontWeight.w900,
                                  color: ctrl.progresoUmbral >= 1.0
                                      ? ColoresApp.alerta
                                      : ColoresApp.marino,
                                ),
                              ),
                              const Padding(
                                padding: EdgeInsets.only(bottom: 8, left: 6),
                                child: Text(
                                  'm/s²',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: ColoresApp.textoSecundario,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              Text(
                                '${muestra.gForce.toStringAsFixed(2)} G',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: ColoresApp.primario,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: ctrl.progresoUmbral,
                              minHeight: 10,
                              backgroundColor: ColoresApp.borde,
                              color: ctrl.progresoUmbral >= 0.85
                                  ? ColoresApp.alerta
                                  : ColoresApp.primario,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Ejes · X: ${muestra.x.toStringAsFixed(1)}  |  Y: ${muestra.y.toStringAsFixed(1)}  |  Z: ${muestra.z.toStringAsFixed(1)}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: ColoresApp.textoSecundario,
                            ),
                          ),
                          if (muestra.errorMessage != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              muestra.errorMessage!,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: ColoresApp.advertencia,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  PanelSimuladorSensor(
                    controlSimulador: widget.controlSimulador,
                  ),
                ],
              ),
            ),
            if (enGracia)
              _OverlayGracia20s(
                segundosRestantes: ctrl.segundosRestantes,
                totalSegundos: AppConstants.fallGraceSeconds,
                picoMs2: ctrl.picoAceleracionMs2,
                onEstoyBien: ctrl.confirmarEstoyBien,
              ),
          ],
        );
      },
    );
  }
}

class _BannerEstado extends StatelessWidget {
  const _BannerEstado({required this.texto, required this.esError});

  final String texto;
  final bool esError;

  @override
  Widget build(BuildContext context) {
    final fondo = esError ? ColoresApp.alertaSuave : ColoresApp.seguroSuave;
    final borde = esError ? ColoresApp.alerta : ColoresApp.seguro;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borde),
      ),
      child: Row(
        children: [
          Icon(
            esError ? Icons.error_outline : Icons.check_circle_outline,
            color: borde,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              texto,
              style: const TextStyle(
                color: ColoresApp.marino,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OverlayGracia20s extends StatelessWidget {
  const _OverlayGracia20s({
    required this.segundosRestantes,
    required this.totalSegundos,
    required this.picoMs2,
    required this.onEstoyBien,
  });

  final int segundosRestantes;
  final int totalSegundos;
  final double picoMs2;
  final VoidCallback onEstoyBien;

  @override
  Widget build(BuildContext context) {
    final progreso = (segundosRestantes / totalSegundos).clamp(0.0, 1.0);

    return Material(
      color: ColoresApp.marino.withValues(alpha: 0.94),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: ColoresApp.advertencia,
                size: 64,
              ),
              const SizedBox(height: 12),
              const Text(
                '¿ESTÁS BIEN?',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Se detectó un impacto fuerte (${picoMs2.toStringAsFixed(1)} m/s²). Si no respondes antes de que termine la cuenta, se alertará al rescatista.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 15,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 30),
              SizedBox(
                width: 160,
                height: 160,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: progreso,
                      strokeWidth: 12,
                      backgroundColor: Colors.white24,
                      color: segundosRestantes <= 5
                          ? ColoresApp.alerta
                          : ColoresApp.advertencia,
                    ),
                    Center(
                      child: Text(
                        '$segundosRestantes s',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 42,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 36),
              SizedBox(
                width: double.infinity,
                height: 62,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: ColoresApp.seguro,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: onEstoyBien,
                  icon: const Icon(Icons.check_circle, size: 28),
                  label: const Text(
                    'ESTOY BIEN (Cancelar alerta)',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}