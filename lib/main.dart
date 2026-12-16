import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/constants/supabase_config.dart';
import 'core/tema_app.dart';
import 'domain/models.dart';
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

class RescateChimborazoApp extends StatelessWidget {
  const RescateChimborazoApp({
    super.key,
    required this.supabaseListo,
  });

  final bool supabaseListo;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Rescate Chimborazo',
      debugShowCheckedModeBanner: false,
      theme: TemaApp.claro,
      home: _InicioNavegacion(supabaseListo: supabaseListo),
    );
  }
}

class _InicioNavegacion extends StatelessWidget {
  const _InicioNavegacion({required this.supabaseListo});

  final bool supabaseListo;

  void _abrirRol(BuildContext context, UserRole rol) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text('Rol: ${rol.title}')),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Pantalla de ${rol.title} lista para conectarse en las siguientes fases.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SelectorRolPage(
      supabaseListo: supabaseListo,
      onSeleccionarRol: (rol) => _abrirRol(context, rol),
    );
  }
}