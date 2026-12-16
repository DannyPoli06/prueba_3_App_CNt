import '../data/sensors/actuador_alarma_dispositivo.dart';
import '../data/sensors/fuentes_acelerometro.dart';
import '../data/services/repositorio_alertas_supabase.dart';
import '../data/services/repositorio_chat_supabase.dart';
import '../data/services/repositorio_clima_open_meteo.dart';
import '../data/services/repositorio_ubicacion_supabase.dart';
import '../domain/contracts.dart';
import '../domain/models.dart';
import '../presentation/controllers/andinista_controller.dart';
import '../presentation/controllers/chat_controller.dart';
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
      repositorioClima = RepositorioClimaOpenMeteo(),
      repositorioChat = RepositorioChatSupabase(
        supabaseActivo: supabaseListo,
      ),
      actuadorAlarma = ActuadorAlarmaDispositivo();

  final bool supabaseListo;
  final AcelerometroConmutableSource _acelerometroConmutable;
  final AlertRepository repositorioAlertas;
  final LocationRepository repositorioUbicacion;
  final WeatherRepository repositorioClima;
  final ChatRepository repositorioChat;
  final AlarmActuator actuadorAlarma;

  AccelerometerSource get fuenteAcelerometro => _acelerometroConmutable;
  SensorSimulatorControl get controlSimulador => _acelerometroConmutable;

  AndinistaController crearAndinistaController() {
    return AndinistaController(
      fuenteAcelerometro: fuenteAcelerometro,
      repositorioAlertas: repositorioAlertas,
      repositorioUbicacion: repositorioUbicacion,
      repositorioChat: repositorioChat,
      actuadorAlarma: actuadorAlarma,
    );
  }

  RescatistaController crearRescatistaController() {
    return RescatistaController(
      repositorioUbicacion: repositorioUbicacion,
      repositorioClima: repositorioClima,
      repositorioAlertas: repositorioAlertas,
      actuadorAlarma: actuadorAlarma,
    );
  }

  ChatController crearChatController(UserRole rol) {
    return ChatController(
      repositorioChat: repositorioChat,
      rolActual: rol,
    );
  }

  void dispose() {
    _acelerometroConmutable.dispose();
    repositorioAlertas.dispose();
    repositorioUbicacion.dispose();
    repositorioClima.dispose();
    repositorioChat.dispose();
    actuadorAlarma.dispose();
  }
}