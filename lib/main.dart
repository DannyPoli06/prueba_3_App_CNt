import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/constants/supabase_config.dart';
import 'core/dependencias_app.dart';
import 'core/tema_app.dart';
import 'domain/models.dart';
import 'presentation/pages/andinista_page.dart';
import 'presentation/pages/selector_rol_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  var supabaseListo = false;
  if (SupabaseConfig.isConfigured) {
    try {
      await Supabase.initialize(
        url: SupabaseConfig.url,
        anonKey: SupabaseConfig.anonKey,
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
    if (rol == UserRole.andinista) {
      final controller = _deps.crearAndinistaController();
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => _ContenedorAndinista(
            controller: controller,
            controlSimulador: _deps.controlSimulador,
          ),
        ),
      );
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text('Rol: ${rol.title}')),
          body: const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Pantalla del Rescatista se conectará en la Fase 7.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16),
              ),
            ),
          ),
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
  });

  final dynamic controller;
  final dynamic controlSimulador;

  @override
  State<_ContenedorAndinista> createState() => _ContenedorAndinistaState();
}

class _ContenedorAndinistaState extends State<_ContenedorAndinista> {
  @override
  void dispose() {
    widget.controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AndinistaPage(
      controller: widget.controller,
      controlSimulador: widget.controlSimulador,
    );
  }
}