import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../../core/tema_app.dart';
import '../../domain/contracts.dart';
import '../../domain/models.dart';

/// Panel visible para el día de la defensa:
/// - Interruptor Real <-> Simulado (opera sobre SensorSimulatorControl externo)
/// - Control deslizante para variar la lectura
/// - Botón "Simular caída" que produce el evento completo
class PanelSimuladorSensor extends StatefulWidget {
  const PanelSimuladorSensor({
    super.key,
    required this.controlSimulador,
  });

  final SensorSimulatorControl controlSimulador;

  @override
  State<PanelSimuladorSensor> createState() => _PanelSimuladorSensorState();
}

class _PanelSimuladorSensorState extends State<PanelSimuladorSensor> {
  StreamSubscription<SensorOrigin>? _subOrigen;
  late bool _esSimulado;
  late double _valorDeslizador;
  bool _simulandoCaida = false;

  @override
  void initState() {
    super.initState();
    _esSimulado = widget.controlSimulador.isSimulated;
    _valorDeslizador = widget.controlSimulador.simulatedAccelerationMs2;
    _subOrigen = widget.controlSimulador.originChanges.listen((origen) {
      if (!mounted) return;
      setState(() {
        _esSimulado = origen == SensorOrigin.simulated;
      });
    });
  }

  @override
  void dispose() {
    _subOrigen?.cancel();
    super.dispose();
  }

  Future<void> _cambiarModo(bool activarSimulado) async {
    setState(() => _esSimulado = activarSimulado);
    await widget.controlSimulador.setOrigin(
      activarSimulado ? SensorOrigin.simulated : SensorOrigin.real,
    );
  }

  Future<void> _ejecutarSimulacionCaida() async {
    if (_simulandoCaida) return;
    setState(() => _simulandoCaida = true);
    try {
      await widget.controlSimulador.triggerSimulatedFall();
    } finally {
      if (mounted) {
        setState(() => _simulandoCaida = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.tune,
                  color: _esSimulado
                      ? ColoresApp.simulado
                      : ColoresApp.textoSecundario,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Simulador de sensor (Defensa)',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: ColoresApp.marino,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: Text(
                _esSimulado ? 'Modo simulado activo' : 'Usando sensor real',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: const Text(
                'El cambio de fuente ocurre fuera de la pantalla mediante inyección.',
                style: TextStyle(fontSize: 12.5),
              ),
              activeThumbColor: ColoresApp.simulado,
              value: _esSimulado,
              onChanged: _cambiarModo,
            ),
            const Divider(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Lectura simulada',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  '${_valorDeslizador.toStringAsFixed(1)} m/s²',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: _valorDeslizador >=
                            AppConstants.fallNetAccelerationThresholdMs2
                        ? ColoresApp.alerta
                        : ColoresApp.simulado,
                  ),
                ),
              ],
            ),
            Slider(
              value: _valorDeslizador,
              min: 0.0,
              max: AppConstants.simulatorMaxAccelerationMs2,
              divisions: 70,
              label: '${_valorDeslizador.toStringAsFixed(1)} m/s²',
              onChanged: _esSimulado
                  ? (nuevoValor) {
                      setState(() => _valorDeslizador = nuevoValor);
                      widget.controlSimulador.setSimulatedAcceleration(
                        nuevoValor,
                      );
                    }
                  : null,
            ),
            Text(
              'Umbral de detección de caída: ${AppConstants.fallNetAccelerationThresholdMs2.toStringAsFixed(0)} m/s²',
              style: const TextStyle(
                fontSize: 12,
                color: ColoresApp.textoSecundario,
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: ColoresApp.alerta,
                  foregroundColor: Colors.white,
                ),
                onPressed: _simulandoCaida ? null : _ejecutarSimulacionCaida,
                icon: const Icon(Icons.warning_rounded),
                label: Text(
                  _simulandoCaida
                      ? 'Generando impacto...'
                      : 'Simular caída (evento completo)',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}