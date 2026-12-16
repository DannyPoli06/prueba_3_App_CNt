import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../../core/tema_app.dart';
import '../../domain/contracts.dart';
import '../../domain/models.dart';
import '../controllers/andinista_controller.dart';
import '../controllers/chat_controller.dart';
import '../widgets/panel_simulador_sensor.dart';
import '../widgets/pastilla_origen_sensor.dart';
import 'chat_page.dart';

class AndinistaPage extends StatefulWidget {
  const AndinistaPage({
    super.key,
    required this.controller,
    required this.controlSimulador,
    this.chatController,
  });

  final AndinistaController controller;
  final SensorSimulatorControl controlSimulador;
  final ChatController? chatController;

  @override
  State<AndinistaPage> createState() => _AndinistaPageState();
}

class _AndinistaPageState extends State<AndinistaPage> {
  int _pestanaActiva = 0;

  @override
  void initState() {
    super.initState();
    widget.controller.iniciar();
    widget.chatController?.iniciar();
  }

  void _cambiarPestana(int indice) {
    setState(() => _pestanaActiva = indice);
    widget.chatController?.marcarChatVisible(indice == 1);
  }

  @override
  Widget build(BuildContext context) {
    final escuchables = <Listenable>[
      widget.controller,
      if (widget.chatController != null) widget.chatController!,
    ];

    return ListenableBuilder(
      listenable: Listenable.merge(escuchables),
      builder: (context, _) {
        final ctrl = widget.controller;
        final muestra = ctrl.ultimaMuestra;
        final enGracia = ctrl.estadoCaida == EstadoCaidaAndinista.gracia20s;
        final alertaEnviada =
            ctrl.estadoCaida == EstadoCaidaAndinista.alertaEnviada;
        final mostrarBannerPermiso =
            !ctrl.estadoPermiso.isGranted &&
            ctrl.estadoPermiso.state != LocationPermissionState.unknown;
        final noLeidos = widget.chatController?.noLeidos ?? 0;

        final vistaMonitoreo = ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (mostrarBannerPermiso)
              _TarjetaPermisoDenegado(
                resultado: ctrl.estadoPermiso,
                onReintentar: ctrl.iniciarTramo,
                onAbrirAjustes: ctrl.abrirAjustesPermiso,
              ),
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
            _TarjetaTramoGps(controller: ctrl),
            const SizedBox(height: 14),
            _TarjetaAcelerometro(controller: ctrl),
            const SizedBox(height: 14),
            PanelSimuladorSensor(
              controlSimulador: widget.controlSimulador,
            ),
          ],
        );

        return Stack(
          children: [
            Scaffold(
              appBar: AppBar(
                title: Text(
                  _pestanaActiva == 0
                      ? 'Andinista · Tramo'
                      : 'Chat con Rescatista',
                ),
                actions: [
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: Center(
                      child: PastillaOrigenSensor(origen: muestra.origin),
                    ),
                  ),
                ],
              ),
              body: widget.chatController == null
                  ? vistaMonitoreo
                  : IndexedStack(
                      index: _pestanaActiva,
                      children: [
                        vistaMonitoreo,
                        ChatPage(controller: widget.chatController!),
                      ],
                    ),
              bottomNavigationBar: widget.chatController == null
                  ? null
                  : NavigationBar(
                      selectedIndex: _pestanaActiva,
                      onDestinationSelected: _cambiarPestana,
                      destinations: [
                        const NavigationDestination(
                          icon: Icon(Icons.terrain_outlined),
                          selectedIcon: Icon(Icons.terrain),
                          label: 'Tramo y Sensor',
                        ),
                        NavigationDestination(
                          icon: Badge(
                            isLabelVisible: noLeidos > 0,
                            label: Text('$noLeidos'),
                            child: const Icon(Icons.chat_bubble_outline),
                          ),
                          selectedIcon: const Icon(Icons.chat_bubble),
                          label: 'Chat en vivo',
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

class _TarjetaTramoGps extends StatelessWidget {
  const _TarjetaTramoGps({required this.controller});

  final AndinistaController controller;

  @override
  Widget build(BuildContext context) {
    final activo = controller.compartiendoUbicacion;
    final ubicacion = controller.ultimaUbicacion;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  activo ? Icons.gps_fixed : Icons.location_off_outlined,
                  color: activo
                      ? ColoresApp.seguro
                      : ColoresApp.textoSecundario,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Ubicación compartida en vivo (cada 15s)',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: ColoresApp.marino,
                    ),
                  ),
                ),
                if (controller.enviandoUbicacion)
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            if (ubicacion != null)
              Text(
                'Última posición enviada (#${controller.puntosEnviados}):\n'
                'Lat: ${ubicacion.latitude.toStringAsFixed(5)} · '
                'Lng: ${ubicacion.longitude.toStringAsFixed(5)} · '
                'Alt: ${ubicacion.altitude.toStringAsFixed(0)} m',
                style: const TextStyle(
                  fontSize: 13,
                  color: ColoresApp.textoSecundario,
                  height: 1.4,
                ),
              )
            else
              Text(
                activo
                    ? 'Obteniendo primera lectura GPS...'
                    : 'Inicia tu tramo para compartir tu ubicación al rescatista.',
                style: const TextStyle(
                  fontSize: 13.5,
                  color: ColoresApp.textoSecundario,
                ),
              ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: activo
                      ? ColoresApp.marino
                      : ColoresApp.seguro,
                  foregroundColor: Colors.white,
                ),
                onPressed: activo
                    ? controller.detenerTramo
                    : controller.iniciarTramo,
                icon: Icon(activo ? Icons.stop_circle : Icons.play_arrow),
                label: Text(
                  activo
                      ? 'Detener tramo y GPS'
                      : 'Iniciar tramo y compartir ubicación',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TarjetaPermisoDenegado extends StatelessWidget {
  const _TarjetaPermisoDenegado({
    required this.resultado,
    required this.onReintentar,
    required this.onAbrirAjustes,
  });

  final LocationPermissionResult resultado;
  final VoidCallback onReintentar;
  final VoidCallback onAbrirAjustes;

  @override
  Widget build(BuildContext context) {
    final requiereAjustes =
        resultado.state == LocationPermissionState.deniedForever ||
        resultado.state == LocationPermissionState.serviceDisabled;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ColoresApp.advertenciaSuave,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ColoresApp.advertencia, width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.shield_outlined, color: ColoresApp.advertencia),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  '¿Por qué necesitamos tu ubicación?',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: ColoresApp.marino,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            resultado.message ??
                'Necesitamos el permiso de ubicación por tu seguridad en el ascenso al Chimborazo para que el rescatista sepa dónde encontrarte.',
            style: const TextStyle(
              color: ColoresApp.marino,
              fontSize: 13.5,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onReintentar,
                  child: const Text('Permitir ubicación'),
                ),
              ),
              if (requiereAjustes) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ColoresApp.advertencia,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(42),
                    ),
                    onPressed: onAbrirAjustes,
                    child: const Text('Abrir ajustes'),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _TarjetaAcelerometro extends StatelessWidget {
  const _TarjetaAcelerometro({required this.controller});

  final AndinistaController controller;

  @override
  Widget build(BuildContext context) {
    final muestra = controller.ultimaMuestra;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.monitor_heart, color: ColoresApp.primario),
                SizedBox(width: 8),
                Expanded(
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
                    color: controller.progresoUmbral >= 1.0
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
                value: controller.progresoUmbral,
                minHeight: 10,
                backgroundColor: ColoresApp.borde,
                color: controller.progresoUmbral >= 0.85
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