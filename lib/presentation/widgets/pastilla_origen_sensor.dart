import 'package:flutter/material.dart';

import '../../core/tema_app.dart';
import '../../domain/models.dart';

/// Pastillita visible en la esquina que indica si la lectura proviene
/// del sensor real o del modo simulado.
class PastillaOrigenSensor extends StatelessWidget {
  const PastillaOrigenSensor({
    super.key,
    required this.origen,
  });

  final SensorOrigin origen;

  @override
  Widget build(BuildContext context) {
    final esSimulado = origen == SensorOrigin.simulated;
    final fondo = esSimulado
        ? ColoresApp.simuladoSuave
        : ColoresApp.seguroSuave;
    final acento = esSimulado ? ColoresApp.simulado : ColoresApp.seguro;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: acento, width: 1.2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            esSimulado ? Icons.science : Icons.sensors,
            size: 14,
            color: acento,
          ),
          const SizedBox(width: 5),
          Text(
            origen.badgeLabel,
            style: TextStyle(
              color: acento,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }
}