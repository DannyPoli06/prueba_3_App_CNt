import '../data/sensors/fuentes_acelerometro.dart';
import '../data/services/repositorio_alertas_supabase.dart';
import '../domain/contracts.dart';
import '../presentation/controllers/andinista_controller.dart';

/// Composition Root: arma e inyecta las dependencias FUERA de las pantallas.
/// Así la UI jamás instancia sensores ni repositorios de Supabase directamente.
class DependenciasApp {
  DependenciasApp({required this.supabaseListo})
    : _acelerometroConmutable = AcelerometroConmutableSource(),
      repositorioAlertas = RepositorioAlertasSupabase(
        supabaseActivo: supabaseListo,
      );

  final bool supabaseListo;
  final AcelerometroConmutableSource _acelerometroConmutable;
  final AlertRepository repositorioAlertas;

  AccelerometerSource get fuenteAcelerometro => _acelerometroConmutable;
  SensorSimulatorControl get controlSimulador => _acelerometroConmutable;

  AndinistaController crearAndinistaController() {
    return AndinistaController(
      fuenteAcelerometro: fuenteAcelerometro,
      repositorioAlertas: repositorioAlertas,
    );
  }

  void dispose() {
    _acelerometroConmutable.dispose();
    repositorioAlertas.dispose();
  }
}