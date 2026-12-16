import 'package:flutter/material.dart';

import '../../core/tema_app.dart';
import '../../domain/models.dart';
import '../controllers/chat_controller.dart';

/// Vista de chat en vivo estilo WhatsApp compartida por Andinista y Rescatista.
/// Muestra el historial persistente en orden y distingue mensajes propios,
/// de la contraparte y mensajes automáticos del sistema.
class ChatPage extends StatefulWidget {
  const ChatPage({
    super.key,
    required this.controller,
  });

  final ChatController controller;

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final TextEditingController _textoController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  int _cantidadAnterior = 0;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_alActualizarMensajes);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_alActualizarMensajes);
    _textoController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _alActualizarMensajes() {
    final total = widget.controller.mensajes.length;
    if (total > _cantidadAnterior) {
      _cantidadAnterior = total;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_scrollController.hasClients) return;
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      });
    }
  }

  Future<void> _enviar() async {
    final texto = _textoController.text;
    if (texto.trim().isEmpty) return;
    final enviado = await widget.controller.enviarMensaje(texto);
    if (enviado && mounted) {
      _textoController.clear();
    }
  }

  String _formatearHora(DateTime fecha) {
    final h = fecha.hour.toString().padLeft(2, '0');
    final m = fecha.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final ctrl = widget.controller;
        final mensajes = ctrl.mensajes;

        return Column(
          children: [
            if (ctrl.error != null)
              Container(
                width: double.infinity,
                color: ColoresApp.alertaSuave,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                child: Text(
                  ctrl.error!,
                  style: const TextStyle(
                    color: ColoresApp.alerta,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            Expanded(
              child: ctrl.cargando && mensajes.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : mensajes.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'Aún no hay mensajes en esta expedición.\nEscribe el primer mensaje para coordinar en vivo.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: ColoresApp.textoSecundario,
                            height: 1.4,
                          ),
                        ),
                      ),
                    )
                  : ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 14,
                      ),
                      itemCount: mensajes.length,
                      itemBuilder: (context, index) {
                        final mensaje = mensajes[index];
                        if (mensaje.isSystem) {
                          return _BurbujaSistema(
                            mensaje: mensaje,
                            hora: _formatearHora(mensaje.createdAt),
                          );
                        }
                        final esPropio =
                            mensaje.senderRole == ctrl.rolActual.asSenderRole;
                        return _BurbujaChat(
                          mensaje: mensaje,
                          esPropio: esPropio,
                          hora: _formatearHora(mensaje.createdAt),
                        );
                      },
                    ),
            ),
            SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 8, 8, 10),
                decoration: const BoxDecoration(
                  color: ColoresApp.superficie,
                  border: Border(top: BorderSide(color: ColoresApp.borde)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _textoController,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _enviar(),
                        decoration: InputDecoration(
                          hintText: 'Escribe un mensaje en vivo...',
                          filled: true,
                          fillColor: ColoresApp.fondo,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      style: IconButton.styleFrom(
                        backgroundColor: ColoresApp.primario,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: ctrl.enviando ? null : _enviar,
                      icon: ctrl.enviando
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.send),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _BurbujaSistema extends StatelessWidget {
  const _BurbujaSistema({required this.mensaje, required this.hora});

  final ChatMessage mensaje;
  final String hora;

  @override
  Widget build(BuildContext context) {
    final esAlerta = mensaje.content.toUpperCase().contains('ALERTA');
    final fondo = esAlerta ? ColoresApp.alertaSuave : ColoresApp.seguroSuave;
    final acento = esAlerta ? ColoresApp.alerta : ColoresApp.seguro;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 320),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: fondo,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: acento.withValues(alpha: 0.45)),
          ),
          child: Column(
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    esAlerta ? Icons.warning_rounded : Icons.verified_user,
                    size: 15,
                    color: acento,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Sistema · $hora',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: acento,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                mensaje.content,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: ColoresApp.marino,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BurbujaChat extends StatelessWidget {
  const _BurbujaChat({
    required this.mensaje,
    required this.esPropio,
    required this.hora,
  });

  final ChatMessage mensaje;
  final bool esPropio;
  final String hora;

  @override
  Widget build(BuildContext context) {
    final alineacion = esPropio ? Alignment.centerRight : Alignment.centerLeft;
    final colorFondo = esPropio ? ColoresApp.primario : ColoresApp.superficie;
    final colorTexto = esPropio ? Colors.white : ColoresApp.marino;
    final colorHora = esPropio ? Colors.white70 : ColoresApp.textoSecundario;

    return Align(
      alignment: alineacion,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.fromLTRB(14, 9, 14, 8),
        constraints: const BoxConstraints(maxWidth: 280),
        decoration: BoxDecoration(
          color: colorFondo,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(esPropio ? 16 : 4),
            bottomRight: Radius.circular(esPropio ? 4 : 16),
          ),
          border: esPropio ? null : Border.all(color: ColoresApp.borde),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!esPropio)
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  mensaje.senderName,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: ColoresApp.primario,
                  ),
                ),
              ),
            Text(
              mensaje.content,
              style: TextStyle(
                color: colorTexto,
                fontSize: 14.5,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.bottomRight,
              child: Text(
                hora,
                style: TextStyle(fontSize: 10.5, color: colorHora),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
