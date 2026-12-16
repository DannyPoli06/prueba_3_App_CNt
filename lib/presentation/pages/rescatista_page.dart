import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/constants/app_constants.dart';
import '../../core/tema_app.dart';
import '../../domain/models.dart';
import '../controllers/chat_controller.dart';
import '../controllers/rescatista_controller.dart';
import '../widgets/pastilla_origen_sensor.dart';
import 'chat_page.dart';

class RescatistaPage extends StatefulWidget {
  const RescatistaPage({
    super.key,
    required this.controller,
    this.chatController,
  });

  final RescatistaController controller;
  final ChatController? chatController;

  @override
  State<RescatistaPage> createState() => _RescatistaPageState();
}

class _RescatistaPageState extends State<RescatistaPage> {
  final MapController _mapController = MapController();
  String? _ultimoIdCentrado;
  bool _seguirAndinista = true;
  int _pestanaActiva = 0;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_alCambiarEstado);
    widget.controller.iniciar();
    widget.chatController?.iniciar();
  }

  @override
  void dispose() {
    widget.controller.removeListener(_alCambiarEstado);
    super.dispose();
  }

  void _cambiarPestana(int indice) {
    setState(() => _pestanaActiva = indice);
    widget.chatController?.marcarChatVisible(indice == 1);
  }

  void _alCambiarEstado() {
    final ubicacion = widget.controller.ubicacionActual;
    if (!_seguirAndinista || ubicacion == null) return;

    final clave =
        ubicacion.id ??
        '${ubicacion.latitude}_${ubicacion.longitude}_${ubicacion.recordedAt.millisecondsSinceEpoch}';
    if (clave == _ultimoIdCentrado) return;
    _ultimoIdCentrado = clave;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _centrarEn(LatLng(ubicacion.latitude, ubicacion.longitude));
    });
  }

  void _centrarEn(LatLng destino) {
    try {
      _mapController.move(destino, _mapController.camera.zoom);
    } catch (_) {}
  }

  String _formatearHora(DateTime fecha) {
    final h = fecha.hour.toString().padLeft(2, '0');
    final m = fecha.minute.toString().padLeft(2, '0');
    final s = fecha.second.toString().padLeft(2, '0');
    return '$h:$m:$s';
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
        final ubicacion = ctrl.ubicacionActual;
        final alertaActiva = ctrl.alertaActiva;
        final noLeidos = widget.chatController?.noLeidos ?? 0;
        final centroInicial = LatLng(
          ctrl.latitudReferencia,
          ctrl.longitudReferencia,
        );
        final puntosRuta = ctrl.recorrido
            .map((p) => LatLng(p.latitude, p.longitude))
            .toList();

        final vistaMapa = Stack(
          children: [
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: centroInicial,
                initialZoom: 14.5,
              ),
              children: [
                TileLayer(
                  urlTemplate:
                      'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: AppConstants.osmUserAgentPackageName,
                ),
                if (puntosRuta.length >= 2)
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: puntosRuta,
                        strokeWidth: 4.5,
                        color: ColoresApp.primario,
                      ),
                    ],
                  ),
                MarkerLayer(
                  markers: [
                    _marcadorRefugio(
                      const LatLng(
                        AppConstants.refugioCarrelLat,
                        AppConstants.refugioCarrelLng,
                      ),
                      'Ref. Carrel',
                    ),
                    _marcadorRefugio(
                      const LatLng(
                        AppConstants.refugioWhymperLat,
                        AppConstants.refugioWhymperLng,
                      ),
                      'Ref. Whymper',
                    ),
                    if (ubicacion != null)
                      Marker(
                        point: LatLng(
                          ubicacion.latitude,
                          ubicacion.longitude,
                        ),
                        width: 110,
                        height: 70,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: ColoresApp.marino,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Text(
                                'Andinista',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: ColoresApp.primario,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2.5,
                                ),
                              ),
                              child: const Icon(
                                Icons.hiking,
                                color: Colors.white,
                                size: 18,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
            Positioned(
              top: 12,
              left: 12,
              right: 12,
              child: _TarjetaClimaFlotante(
                clima: ctrl.climaActual,
                cargando: ctrl.cargandoClima,
                error: ctrl.errorClima,
                usandoUbicacionAndinista: ubicacion != null,
                onActualizar: () => ctrl.actualizarClima(forzar: true),
              ),
            ),
            Positioned(
              bottom: 12,
              left: 12,
              right: 12,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        ubicacion != null
                            ? Icons.radio_button_checked
                            : Icons.hourglass_bottom,
                        color: ubicacion != null
                            ? ColoresApp.seguro
                            : ColoresApp.advertencia,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ubicacion != null
                            ? Text(
                                'Andinista en vivo · ${_formatearHora(ubicacion.recordedAt)}\n'
                                'Lat: ${ubicacion.latitude.toStringAsFixed(5)} · '
                                'Lng: ${ubicacion.longitude.toStringAsFixed(5)} · '
                                'Puntos: ${ctrl.recorrido.length}',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: ColoresApp.marino,
                                ),
                              )
                            : Text(
                                ctrl.cargandoMapa
                                    ? 'Cargando última ubicación...'
                                    : 'Esperando que el andinista inicie su tramo (se actualiza solo cada 15s).',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: ColoresApp.textoSecundario,
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );

        return Stack(
          children: [
            Scaffold(
              appBar: AppBar(
                title: Text(
                  _pestanaActiva == 0
                      ? 'Rescatista · Mapa en vivo'
                      : 'Chat con Andinista',
                ),
                actions: [
                  if (_pestanaActiva == 0)
                    IconButton(
                      tooltip: _seguirAndinista
                          ? 'Seguimiento automático activo'
                          : 'Activar seguimiento automático',
                      onPressed: () {
                        setState(() => _seguirAndinista = !_seguirAndinista);
                        if (_seguirAndinista) {
                          _centrarEn(centroInicial);
                        }
                      },
                      icon: Icon(
                        _seguirAndinista
                            ? Icons.my_location
                            : Icons.location_searching,
                      ),
                    ),
                ],
              ),
              body: widget.chatController == null
                  ? vistaMapa
                  : IndexedStack(
                      index: _pestanaActiva,
                      children: [
                        vistaMapa,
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
                          icon: Icon(Icons.map_outlined),
                          selectedIcon: Icon(Icons.map),
                          label: 'Mapa y Clima',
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
            if (alertaActiva != null)
              _OverlayEmergenciaRescatista(
                alerta: alertaActiva,
                clima: ctrl.climaActual,
                onSilenciarYAtender: () async {
                  final lat = alertaActiva.latitude;
                  final lng = alertaActiva.longitude;
                  await ctrl.atenderYSilenciarAlerta();
                  if (lat != null && lng != null) {
                    _centrarEn(LatLng(lat, lng));
                  }
                },
              ),
          ],
        );
      },
    );
  }

  Marker _marcadorRefugio(LatLng punto, String etiqueta) {
    return Marker(
      point: punto,
      width: 96,
      height: 54,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: ColoresApp.seguro),
            ),
            child: Text(
              etiqueta,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: ColoresApp.seguro,
              ),
            ),
          ),
          const Icon(Icons.cabin, color: ColoresApp.seguro, size: 22),
        ],
      ),
    );
  }
}

class _TarjetaClimaFlotante extends StatelessWidget {
  const _TarjetaClimaFlotante({
    required this.clima,
    required this.cargando,
    required this.error,
    required this.usandoUbicacionAndinista,
    required this.onActualizar,
  });

  final WeatherSnapshot? clima;
  final bool cargando;
  final String? error;
  final bool usandoUbicacionAndinista;
  final VoidCallback onActualizar;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            const Icon(Icons.thermostat, color: ColoresApp.primario, size: 28),
            const SizedBox(width: 10),
            Expanded(
              child: clima != null
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${clima!.temperatureC.toStringAsFixed(1)} °C  ·  Viento ${clima!.windSpeedKmh.toStringAsFixed(1)} km/h',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: ColoresApp.marino,
                          ),
                        ),
                        Text(
                          '${clima!.description} · ${usandoUbicacionAndinista ? 'Posición del andinista' : 'Refugio Chimborazo'}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: ColoresApp.textoSecundario,
                          ),
                        ),
                      ],
                    )
                  : Text(
                      error ??
                          (cargando
                              ? 'Consultando clima en Open-Meteo...'
                              : 'Sin datos de clima aún.'),
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: ColoresApp.textoSecundario,
                      ),
                    ),
            ),
            IconButton(
              tooltip: 'Actualizar clima',
              onPressed: cargando ? null : onActualizar,
              icon: cargando
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh),
            ),
          ],
        ),
      ),
    );
  }
}

class _OverlayEmergenciaRescatista extends StatelessWidget {
  const _OverlayEmergenciaRescatista({
    required this.alerta,
    required this.clima,
    required this.onSilenciarYAtender,
  });

  final FallAlert alerta;
  final WeatherSnapshot? clima;
  final VoidCallback onSilenciarYAtender;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: ColoresApp.alerta.withValues(alpha: 0.96),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.notifications_active,
                  color: Colors.white,
                  size: 72,
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                '¡ALERTA DE CAÍDA!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 10),
              PastillaOrigenSensor(origen: alerta.sensorOrigin),
              const SizedBox(height: 14),
              Text(
                alerta.message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  height: 1.4,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 18),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    Text(
                      'Pico detectado: ${alerta.peakAccelerationMs2.toStringAsFixed(1)} m/s²',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      alerta.latitude != null && alerta.longitude != null
                          ? 'Coordenadas: ${alerta.latitude!.toStringAsFixed(5)}, ${alerta.longitude!.toStringAsFixed(5)}'
                          : 'Coordenadas: revisa la última ubicación en el mapa',
                      style: const TextStyle(color: Colors.white70),
                    ),
                    if (clima != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Clima: ${clima!.temperatureC.toStringAsFixed(1)} °C · Viento ${clima!.windSpeedKmh.toStringAsFixed(1)} km/h',
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                height: 62,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: ColoresApp.alerta,
                  ),
                  onPressed: onSilenciarYAtender,
                  icon: const Icon(Icons.volume_off, size: 28),
                  label: const Text(
                    'SILENCIAR Y ATENDER RESCATE',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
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