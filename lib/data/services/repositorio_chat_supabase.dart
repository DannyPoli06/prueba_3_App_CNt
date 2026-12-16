import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/supabase_config.dart';
import '../../domain/contracts.dart';
import '../../domain/models.dart';

class RepositorioChatSupabase implements ChatRepository {
  RepositorioChatSupabase({
    required bool supabaseActivo,
    SupabaseClient? cliente,
  }) : _supabaseActivo = supabaseActivo,
       _cliente = supabaseActivo ? (cliente ?? Supabase.instance.client) : null;

  final bool _supabaseActivo;
  final SupabaseClient? _cliente;

  final List<ChatMessage> _memoriaLocal = [];
  final StreamController<ChatMessage> _controller =
      StreamController<ChatMessage>.broadcast();
  RealtimeChannel? _canal;
  bool _suscrito = false;
  bool _desechado = false;

  @override
  Future<List<ChatMessage>> fetchHistory() async {
    if (!_supabaseActivo || _cliente == null) {
      return List.unmodifiable(_memoriaLocal);
    }

    final filas = await _cliente
        .from(SupabaseConfig.chatMessagesTable)
        .select()
        .eq('expedition_id', AppConstants.expeditionId)
        .order('created_at', ascending: true);

    return filas.map(ChatMessage.fromMap).toList();
  }

  @override
  Future<ChatMessage> sendMessage({
    required MessageSenderRole senderRole,
    required String senderName,
    required String content,
  }) async {
    final limpio = content.trim();
    if (!_supabaseActivo || _cliente == null) {
      final local = ChatMessage(
        id: 'local-${DateTime.now().microsecondsSinceEpoch}',
        senderRole: senderRole,
        senderName: senderName,
        content: limpio,
        createdAt: DateTime.now(),
      );
      _memoriaLocal.add(local);
      if (!_desechado && !_controller.isClosed) {
        _controller.add(local);
      }
      return local;
    }

    final fila = await _cliente
        .from(SupabaseConfig.chatMessagesTable)
        .insert({
          'expedition_id': AppConstants.expeditionId,
          'sender_role': senderRole.code,
          'sender_name': senderName,
          'content': limpio,
        })
        .select()
        .single();

    return ChatMessage.fromMap(fila);
  }

  @override
  Stream<ChatMessage> watchNewMessages() {
    if (_supabaseActivo && _cliente != null && !_suscrito && !_desechado) {
      _suscrito = true;
      _canal = _cliente
          .channel('chat_${AppConstants.expeditionId}')
          .onPostgresChanges(
            event: PostgresChangeEvent.insert,
            schema: 'public',
            table: SupabaseConfig.chatMessagesTable,
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'expedition_id',
              value: AppConstants.expeditionId,
            ),
            callback: (payload) {
              final data = payload.newRecord;
              if (data.isNotEmpty && !_desechado && !_controller.isClosed) {
                _controller.add(ChatMessage.fromMap(data));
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
