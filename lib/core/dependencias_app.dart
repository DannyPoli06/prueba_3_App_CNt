import '../data/sensors/fuentes_acelerometro.dart';
import '../data/services/repositorio_alertas_supabase.dart';
import '../data/services/repositorio_clima_open_meteo.dart';
import '../data/services/repositorio_ubicacion_supabase.dart';
import '../domain/contracts.dart';
import '../presentation/controllers/andinista_controller.dart';
import '../presentation/controllers/rescatista_controller.dart';

/// Composition Root: arma e inyecta las dependencias FUERA de las pantallas.
class DependenciasApp {
  DependenciasApp({required this.supabaseListo})
    : _acelerometroConmutable = AcelerometroConmutableSource(),
      repositorioAlertas = RepositorioAlertasSupabase(
        supabaseActivo: supabaseListo,
      ),
      repositorioUbicacion = RepositorioUbicacionSupabase(
        supabaseActivo: supabaseListo,
      ),
      repositorioClima = RepositorioClimaOpenMeteo();

  final bool supabaseListo;
  final AcelerometroConmutableSource _acelerometroConmutable;
  final AlertRepository repositorioAlertas;
  final LocationRepository repositorioUbicacion;
  final WeatherRepository repositorioClima;

  AccelerometerSource get fuenteAcelerometro => _acelerometroConmutable;
  SensorSimulatorControl get controlSimulador => _acelerometroConmutable;

  AndinistaController crearAndinistaController() {
    return AndinistaController(
      fuenteAcelerometro: fuenteAcelerometro,
      repositorioAlertas: repositorioAlertas,
      repositorioUbicacion: repositorioUbicacion,
    );
  }

  RescatistaController crearRescatistaController() {
    return RescatistaController(
      repositorioUbicacion: repositorioUbicacion,
      repositorioClima: repositorioClima,
      repositorioAlertas: repositorioAlertas,
    );
  }

  void dispose() {
    _acelerometroConmutable.dispose();
    repositorioAlertas.dispose();
    repositorioUbicacion.dispose();
    repositorioClima.dispose();
  }
}