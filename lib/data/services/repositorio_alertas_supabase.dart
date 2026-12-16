import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/supabase_config.dart';
import '../../domain/contracts.dart';
import '../../domain/models.dart';

class RepositorioAlertasSupabase implements AlertRepository {
  RepositorioAlertasSupabase({
    required bool supabaseActivo,
    SupabaseClient? cliente,
  }) : _supabaseActivo = supabaseActivo,
       _cliente = supabaseActivo ? (cliente ?? Supabase.instance.client) : null;

  final bool _supabaseActivo;
  final SupabaseClient? _cliente;

  final StreamController<FallAlert> _controller =
      StreamController<FallAlert>.broadcast();
  RealtimeChannel? _canal;
  bool _suscrito = false;
  bool _desechado = false;

  @override
  Future<FallAlert> createFallAlert({
    required SensorOrigin sensorOrigin,
    required double peakAccelerationMs2,
    double? latitude,
    double? longitude,
    String? message,
  }) async {
    final texto =
        message ??
        'Posible caída detectada sin respuesta en ${AppConstants.fallGraceSeconds} segundos.';

    if (!_supabaseActivo || _cliente == null) {
      return FallAlert(
        id: 'local-${DateTime.now().millisecondsSinceEpoch}',
        status: FallAlertStatus.active,
        sensorOrigin: sensorOrigin,
        peakAccelerationMs2: peakAccelerationMs2,
        latitude: latitude,
        longitude: longitude,
        message: texto,
        createdAt: DateTime.now(),
      );
    }

    final fila = await _cliente
        .from(SupabaseConfig.fallAlertsTable)
        .insert({
          'expedition_id': AppConstants.expeditionId,
          'status': FallAlertStatus.active.code,
          'sensor_origin': sensorOrigin.code,
          'peak_acceleration_ms2': peakAccelerationMs2,
          'latitude': latitude,
          'longitude': longitude,
          'message': texto,
        })
        .select()
        .single();

    return FallAlert.fromMap(fila);
  }

  @override
  Future<List<FallAlert>> fetchActiveAlerts() async {
    if (!_supabaseActivo || _cliente == null) {
      return const [];
    }

    final filas = await _cliente
        .from(SupabaseConfig.fallAlertsTable)
        .select()
        .eq('expedition_id', AppConstants.expeditionId)
        .eq('status', FallAlertStatus.active.code)
        .order('created_at', ascending: false);

    return filas.map(FallAlert.fromMap).toList();
  }

  @override
  Future<void> acknowledgeAlert(String alertId) async {
    if (!_supabaseActivo || _cliente == null) return;

    await _cliente
        .from(SupabaseConfig.fallAlertsTable)
        .update({
          'status': FallAlertStatus.acknowledged.code,
          'acknowledged_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', alertId);
  }

  @override
  Stream<FallAlert> watchAlerts() {
    if (_supabaseActivo && _cliente != null && !_suscrito && !_desechado) {
      _suscrito = true;
      _canal = _cliente
          .channel('alertas_${AppConstants.expeditionId}')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: SupabaseConfig.fallAlertsTable,
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'expedition_id',
              value: AppConstants.expeditionId,
            ),
            callback: (payload) {
              final data = payload.newRecord;
              if (data.isNotEmpty && !_desechado && !_controller.isClosed) {
                _controller.add(FallAlert.fromMap(data));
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