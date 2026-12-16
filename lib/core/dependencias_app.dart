import '../data/sensors/fuentes_acelerometro.dart';
import '../data/services/repositorio_alertas_supabase.dart';
import '../data/services/repositorio_ubicacion_supabase.dart';
import '../domain/contracts.dart';
import '../presentation/controllers/andinista_controller.dart';

/// Composition Root: arma e inyecta las dependencias FUERA de las pantallas.
class DependenciasApp {
  DependenciasApp({required this.supabaseListo})
    : _acelerometroConmutable = AcelerometroConmutableSource(),
      repositorioAlertas = RepositorioAlertasSupabase(
        supabaseActivo: supabaseListo,
      ),
      repositorioUbicacion = RepositorioUbicacionSupabase(
        supabaseActivo: supabaseListo,
      );

  final bool supabaseListo;
  final AcelerometroConmutableSource _acelerometroConmutable;
  final AlertRepository repositorioAlertas;
  final LocationRepository repositorioUbicacion;

  AccelerometerSource get fuenteAcelerometro => _acelerometroConmutable;
  SensorSimulatorControl get controlSimulador => _acelerometroConmutable;

  AndinistaController crearAndinistaController() {
    return AndinistaController(
      fuenteAcelerometro: fuenteAcelerometro,
      repositorioAlertas: repositorioAlertas,
      repositorioUbicacion: repositorioUbicacion,
    );
  }

  void dispose() {
    _acelerometroConmutable.dispose();
    repositorioAlertas.dispose();
    repositorioUbicacion.dispose();
  }
}