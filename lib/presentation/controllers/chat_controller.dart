import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/constants/app_constants.dart';
import '../../domain/contracts.dart';
import '../../domain/models.dart';

class ChatController extends ChangeNotifier {
  ChatController({
    required this._repositorioChat,
    required this.rolActual,
    this.intervaloRespaldo = const Duration(seconds: 3),
  });

  final ChatRepository _repositorioChat;
  final UserRole rolActual;
  final Duration? intervaloRespaldo;

  StreamSubscription<ChatMessage>? _subMensajes;
  Timer? _timerRespaldo;
  final List<ChatMessage> _mensajes = [];
  bool _cargando = false;
  bool _enviando = false;
  bool _chatVisible = false;
  int _noLeidos = 0;
  String? _error;
  bool _iniciado = false;
  bool _desechado = false;

  List<ChatMessage> get mensajes => List.unmodifiable(_mensajes);
  bool get cargando => _cargando;
  bool get enviando => _enviando;
  int get noLeidos => _noLeidos;
  String? get error => _error;

  String get _nombreRemitente => rolActual == UserRole.andinista
      ? AppConstants.climberName
      : AppConstants.rescuerName;

  Future<void> iniciar() async {
    if (_iniciado || _desechado) return;
    _iniciado = true;
    _cargando = true;
    _error = null;
    _notificarSeguro();

    _subMensajes = _repositorioChat.watchNewMessages().listen(
      _alRecibirMensajeEnVivo,
    );

    try {
      final historial = await _repositorioChat.fetchHistory();
      if (_desechado) return;
      for (final mensaje in historial) {
        _insertarSinDuplicar(mensaje);
      }
      _ordenarMensajes();
      _error = null;
    } catch (error) {
      _error = 'No se pudo cargar el historial del chat: $error';
    } finally {
      _cargando = false;
      _notificarSeguro();
    }

    if (intervaloRespaldo != null && !_desechado) {
      _timerRespaldo?.cancel();
      _timerRespaldo = Timer.periodic(intervaloRespaldo!, (_) {
        _sincronizarSilencioso();
      });
    }
  }

  Future<void> _sincronizarSilencioso() async {
    if (_desechado) return;
    try {
      final historial = await _repositorioChat.fetchHistory();
      if (_desechado) return;
      var huboNuevos = false;
      for (final mensaje in historial) {
        if (_insertarSinDuplicar(mensaje)) {
          huboNuevos = true;
          final esPropio = mensaje.senderRole == rolActual.asSenderRole;
          if (!_chatVisible && !esPropio) {
            _noLeidos += 1;
          }
        }
      }
      if (huboNuevos) {
        _ordenarMensajes();
        _notificarSeguro();
      }
    } catch (_) {}
  }

  void marcarChatVisible(bool visible) {
    _chatVisible = visible;
    if (visible && _noLeidos > 0) {
      _noLeidos = 0;
      _notificarSeguro();
    }
  }

  Future<bool> enviarMensaje(String texto) async {
    final limpio = texto.trim();
    if (limpio.isEmpty || _enviando || _desechado) {
      return false;
    }

    _enviando = true;
    _error = null;
    _notificarSeguro();

    try {
      final enviado = await _repositorioChat.sendMessage(
        senderRole: rolActual.asSenderRole,
        senderName: _nombreRemitente,
        content: limpio,
      );
      if (_desechado) return false;
      _insertarSinDuplicar(enviado);
      _ordenarMensajes();
      return true;
    } catch (error) {
      _error = 'No se pudo enviar el mensaje: $error';
      return false;
    } finally {
      _enviando = false;
      _notificarSeguro();
    }
  }

  void _alRecibirMensajeEnVivo(ChatMessage mensaje) {
    if (_desechado) return;
    final esNuevo = _insertarSinDuplicar(mensaje);
    if (!esNuevo) return;

    _ordenarMensajes();
    final esPropio = mensaje.senderRole == rolActual.asSenderRole;
    if (!_chatVisible && !esPropio) {
      _noLeidos += 1;
    }
    _notificarSeguro();
  }

  bool _insertarSinDuplicar(ChatMessage mensaje) {
    final yaExiste = _mensajes.any((item) => item.id == mensaje.id);
    if (yaExiste) return false;
    _mensajes.add(mensaje);
    return true;
  }

  void _ordenarMensajes() {
    _mensajes.sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  void _notificarSeguro() {
    if (!_desechado) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _desechado = true;
    _timerRespaldo?.cancel();
    _subMensajes?.cancel();
    super.dispose();
  }
}
