import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/constants/app_constants.dart';
import '../../core/tema_app.dart';
import '../../domain/models.dart';
import '../controllers/rescatista_controller.dart';

class RescatistaPage extends StatefulWidget {
  const RescatistaPage({
    super.key,
    required this.controller,
  });

  final RescatistaController controller;

  @override
  State<RescatistaPage> createState() => _RescatistaPageState();
}

class _RescatistaPageState extends State<RescatistaPage> {
  final MapController _mapController = MapController();
  String? _ultimoIdCentrado;
  bool _seguirAndinista = true;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_alCambiarEstado);
    widget.controller.iniciar();
  }

  @override
  void dispose() {
    widget.controller.removeListener(_alCambiarEstado);
    super.dispose();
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
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final ctrl = widget.controller;
        final ubicacion = ctrl.ubicacionActual;
        final centroInicial = LatLng(
          ctrl.latitudReferencia,
          ctrl.longitudReferencia,
        );
        final puntosRuta = ctrl.recorrido
            .map((p) => LatLng(p.latitude, p.longitude))
            .toList();

        return Scaffold(
          appBar: AppBar(
            title: const Text('Rescatista · Mapa en vivo'),
            actions: [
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
                  _seguirAndinista ? Icons.my_location : Icons.location_searching,
                ),
              ),
            ],
          ),
          body: Stack(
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
          ),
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