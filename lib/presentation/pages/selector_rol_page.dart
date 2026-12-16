import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../../core/tema_app.dart';
import '../../domain/models.dart';

class SelectorRolPage extends StatelessWidget {
  const SelectorRolPage({
    super.key,
    required this.supabaseListo,
    required this.onSeleccionarRol,
  });

  final bool supabaseListo;
  final ValueChanged<UserRole> onSeleccionarRol;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Rescate Chimborazo · CNT'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: ColoresApp.marino,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.terrain, color: Colors.white, size: 28),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Operación Refugios del Chimborazo',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Selecciona el rol de este dispositivo. Los roles están predefinidos para la operación en campo (sin inicio de sesión).',
                    style: TextStyle(color: Colors.white70, height: 1.4),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (!supabaseListo)
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: ColoresApp.advertenciaSuave,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: ColoresApp.advertencia),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.warning_amber_rounded, color: ColoresApp.advertencia),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Falta pegar tu Publishable / Anon Key en lib/core/constants/supabase_config.dart para sincronizar en tiempo real.',
                        style: TextStyle(
                          color: ColoresApp.marino,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            _TarjetaRol(
              titulo: 'Andinista',
              subtitulo: AppConstants.climberName,
              descripcion:
                  'Sube al refugio compartiendo GPS cada 15s, monitorea caídas con acelerómetro (20s de gracia) y chatea en vivo.',
              icono: Icons.hiking,
              colorAcento: ColoresApp.primario,
              colorFondoIcono: ColoresApp.primarioSuave,
              onTap: () => onSeleccionarRol(UserRole.andinista),
            ),
            const SizedBox(height: 14),
            _TarjetaRol(
              titulo: 'Rescatista',
              subtitulo: AppConstants.rescuerName,
              descripcion:
                  'Monitorea la ruta en vivo sobre OpenStreetMap, consulta temperatura y viento, recibe alertas sonoras y responde el chat.',
              icono: Icons.health_and_safety,
              colorAcento: ColoresApp.seguro,
              colorFondoIcono: ColoresApp.seguroSuave,
              onTap: () => onSeleccionarRol(UserRole.rescatista),
            ),
          ],
        ),
      ),
    );
  }
}

class _TarjetaRol extends StatelessWidget {
  const _TarjetaRol({
    required this.titulo,
    required this.subtitulo,
    required this.descripcion,
    required this.icono,
    required this.colorAcento,
    required this.colorFondoIcono,
    required this.onTap,
  });

  final String titulo;
  final String subtitulo;
  final String descripcion;
  final IconData icono;
  final Color colorAcento;
  final Color colorFondoIcono;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colorFondoIcono,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icono, color: colorAcento, size: 30),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titulo,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: ColoresApp.marino,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitulo,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: colorAcento,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      descripcion,
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: ColoresApp.textoSecundario,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: ColoresApp.textoSecundario),
            ],
          ),
        ),
      ),
    );
  }
}