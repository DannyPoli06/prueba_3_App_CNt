import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/constants/supabase_config.dart';
import 'core/dependencias_app.dart';
import 'core/tema_app.dart';
import 'domain/contracts.dart';
import 'domain/models.dart';
import 'presentation/controllers/andinista_controller.dart';
import 'presentation/controllers/chat_controller.dart';
import 'presentation/controllers/rescatista_controller.dart';
import 'presentation/pages/andinista_page.dart';
import 'presentation/pages/rescatista_page.dart';
import 'presentation/pages/selector_rol_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  var supabaseListo = false;
  if (SupabaseConfig.isConfigured) {
    try {
      await Supabase.initialize(
        url: SupabaseConfig.url,
        publishableKey: SupabaseConfig.anonKey,
      );
      supabaseListo = true;
    } catch (_) {
      supabaseListo = false;
    }
  }

  runApp(RescateChimborazoApp(supabaseListo: supabaseListo));
}

class RescateChimborazoApp extends StatefulWidget {
  const RescateChimborazoApp({
    super.key,
    required this.supabaseListo,
  });

  final bool supabaseListo;

  @override
  State<RescateChimborazoApp> createState() => _RescateChimborazoAppState();
}

class _RescateChimborazoAppState extends State<RescateChimborazoApp> {
  late final DependenciasApp _deps;

  @override
  void initState() {
    super.initState();
    _deps = DependenciasApp(supabaseListo: widget.supabaseListo);
  }

  @override
  void dispose() {
    _deps.dispose();
    super.dispose();
  }

  void _abrirRol(BuildContext context, UserRole rol) {
    final chatController = _deps.crearChatController(rol);
    if (rol == UserRole.andinista) {
      final controller = _deps.crearAndinistaController();
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => _ContenedorAndinista(
            controller: controller,
            controlSimulador: _deps.controlSimulador,
            chatController: chatController,
          ),
        ),
      );
      return;
    }

    final controller = _deps.crearRescatistaController();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _ContenedorRescatista(
          controller: controller,
          chatController: chatController,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Rescate Chimborazo',
      debugShowCheckedModeBanner: false,
      theme: TemaApp.claro,
      home: Builder(
        builder: (navContext) => SelectorRolPage(
          supabaseListo: widget.supabaseListo,
          onSeleccionarRol: (rol) => _abrirRol(navContext, rol),
        ),
      ),
    );
  }
}

class _ContenedorAndinista extends StatefulWidget {
  const _ContenedorAndinista({
    required this.controller,
    required this.controlSimulador,
    required this.chatController,
  });

  final AndinistaController controller;
  final SensorSimulatorControl controlSimulador;
  final ChatController chatController;

  @override
  State<_ContenedorAndinista> createState() => _ContenedorAndinistaState();
}

class _ContenedorAndinistaState extends State<_ContenedorAndinista> {
  @override
  void dispose() {
    widget.controller.dispose();
    widget.chatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AndinistaPage(
      controller: widget.controller,
      controlSimulador: widget.controlSimulador,
      chatController: widget.chatController,
    );
  }
}

class _ContenedorRescatista extends StatefulWidget {
  const _ContenedorRescatista({
    required this.controller,
    required this.chatController,
  });

  final RescatistaController controller;
  final ChatController chatController;

  @override
  State<_ContenedorRescatista> createState() => _ContenedorRescatistaState();
}

class _ContenedorRescatistaState extends State<_ContenedorRescatista> {
  @override
  void dispose() {
    widget.controller.dispose();
    widget.chatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RescatistaPage(
      controller: widget.controller,
      chatController: widget.chatController,
    );
  }
}