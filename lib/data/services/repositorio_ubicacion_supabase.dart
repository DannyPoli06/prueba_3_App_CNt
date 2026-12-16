import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/supabase_config.dart';
import '../../domain/contracts.dart';
import '../../domain/models.dart';

class RepositorioUbicacionSupabase implements LocationRepository {
  RepositorioUbicacionSupabase({
    required bool supabaseActivo,
    SupabaseClient? cliente,
  }) : _supabaseActivo = supabaseActivo,
       _cliente = supabaseActivo ? (cliente ?? Supabase.instance.client) : null;

  final bool _supabaseActivo;
  final SupabaseClient? _cliente;

  final StreamController<ClimberLocation> _controller =
      StreamController<ClimberLocation>.broadcast();
  RealtimeChannel? _canal;
  bool _suscrito = false;
  bool _desechado = false;

  static const String _mensajeSeguridadPermiso =
      'Tu ubicación es fundamental para tu seguridad en el ascenso al Chimborazo. '
      'El rescatista en el refugio la necesita para seguir tu tramo cada 15 segundos '
      'y ubicarte de inmediato si sufres una caída.';

  @override
  Future<LocationPermissionResult> ensurePermission() async {
    try {
      final gpsActivo = await Geolocator.isLocationServiceEnabled();
      if (!gpsActivo) {
        return const LocationPermissionResult(
          state: LocationPermissionState.serviceDisabled,
          message:
              'El GPS del teléfono está apagado. $_mensajeSeguridadPermiso '
              'Activa la ubicación en ajustes para iniciar tu tramo.',
        );
      }

      var permiso = await Geolocator.checkPermission();
      if (permiso == LocationPermission.denied) {
        permiso = await Geolocator.requestPermission();
      }

      if (permiso == LocationPermission.denied) {
        return const LocationPermissionResult(
          state: LocationPermissionState.denied,
          message:
              'Permiso de ubicación denegado. $_mensajeSeguridadPermiso '
              'Puedes otorgarlo cuando estés listo; la aplicación seguirá funcionando.',
        );
      }

      if (permiso == LocationPermission.deniedForever) {
        return const LocationPermissionResult(
          state: LocationPermissionState.deniedForever,
          message:
              'El permiso de ubicación está bloqueado permanentemente. '
              '$_mensajeSeguridadPermiso Abre los ajustes del teléfono para habilitarlo.',
        );
      }

      return const LocationPermissionResult(
        state: LocationPermissionState.granted,
      );
    } catch (error) {
      return LocationPermissionResult(
        state: LocationPermissionState.error,
        message:
            'No se pudo verificar el GPS en este dispositivo ($error). '
            '$_mensajeSeguridadPermiso',
      );
    }
  }

  @override
  Future<ClimberLocation?> getCurrentDeviceLocation() async {
    try {
      final posicion = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
      return ClimberLocation(
        latitude: posicion.latitude,
        longitude: posicion.longitude,
        altitude: posicion.altitude,
        accuracyMeters: posicion.accuracy,
        recordedAt: DateTime.now(),
      );
    } catch (_) {
      try {
        final ultima = await Geolocator.getLastKnownPosition();
        if (ultima != null) {
          return ClimberLocation(
            latitude: ultima.latitude,
            longitude: ultima.longitude,
            altitude: ultima.altitude,
            accuracyMeters: ultima.accuracy,
            recordedAt: DateTime.now(),
          );
        }
      } catch (_) {}
      return null;
    }
  }

  @override
  Future<void> openAppSettings() async {
    try {
      await Geolocator.openAppSettings();
    } catch (_) {}
  }

  @override
  Future<void> openLocationSettings() async {
    try {
      await Geolocator.openLocationSettings();
    } catch (_) {}
  }

  @override
  Future<ClimberLocation> saveLocation(ClimberLocation location) async {
    if (!_supabaseActivo || _cliente == null) {
      return location;
    }

    final fila = await _cliente
        .from(SupabaseConfig.locationsTable)
        .insert(location.toInsertMap(AppConstants.expeditionId))
        .select()
        .single();

    return ClimberLocation.fromMap(fila);
  }

  @override
  Future<List<ClimberLocation>> fetchRecentLocations({int limit = 50}) async {
    if (!_supabaseActivo || _cliente == null) {
      return const [];
    }

    final filas = await _cliente
        .from(SupabaseConfig.locationsTable)
        .select()
        .eq('expedition_id', AppConstants.expeditionId)
        .order('recorded_at', ascending: false)
        .limit(limit);

    return filas.map(ClimberLocation.fromMap).toList().reversed.toList();
  }

  @override
  Stream<ClimberLocation> watchLiveLocations() {
    if (_supabaseActivo && _cliente != null && !_suscrito && !_desechado) {
      _suscrito = true;
      _canal = _cliente
          .channel('ubicaciones_${AppConstants.expeditionId}')
          .onPostgresChanges(
            event: PostgresChangeEvent.insert,
            schema: 'public',
            table: SupabaseConfig.locationsTable,
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'expedition_id',
              value: AppConstants.expeditionId,
            ),
            callback: (payload) {
              final data = payload.newRecord;
              if (data.isNotEmpty && !_desechado && !_controller.isClosed) {
                _controller.add(ClimberLocation.fromMap(data));
              }
            },
          )
          .subscribe();
    }
    return _controller.stream;
  }

  @override
  void dispose() {
    _desechado = true;
    if (_canal != null && _cliente != null) {
      _cliente.removeChannel(_canal!);
      _canal = null;
    }
    _controller.close();
  }
}