# Rescate Chimborazo · App de Monitoreo y Seguridad

Aplicación móvil en **Flutter** diseñada para técnicos que ascienden a los refugios del volcán Chimborazo (**Andinista**) y el guardia en el refugio (**Rescatista**).

## Roles de la aplicación (datos predefinidos, sin Supabase Auth)
- **Andinista:** comparte su ubicación GPS cada **15 segundos**, monitorea caídas con el acelerómetro (real o simulado), cuenta con **20 segundos de gracia** y botón **"Estoy bien"** antes de escalar alertas, y se comunica mediante chat en vivo.
- **Rescatista:** visualiza en tiempo real el marcador y recorrido del andinista en **OpenStreetMap** sin recargar la pantalla, consulta **temperatura y viento** desde **Open-Meteo**, recibe alertas sonoras y visuales de emergencia si no hay respuesta en 20s, y responde en el chat persistente.

## Arquitectura y Tecnologías
- **Flutter** con arquitectura separada por capas (`core/`, `domain/`, `data/`, `presentation/`): las pantallas no acceden directamente al acelerómetro, GPS, Supabase ni Open-Meteo.
- **Simulador de defensa desacoplado:** el cambio entre sensor real (`sensors_plus`) y simulado se realiza **fuera de la pantalla** mediante `AcelerometroConmutableSource`, mostrando una pastilla visible (`SENSOR REAL` / `MODO SIMULADO`) en la esquina superior derecha.
- **Supabase + Realtime:** persistencia y sincronización en vivo de ubicaciones (`chimborazo_locations`), alertas (`chimborazo_fall_alerts`) y chat (`chimborazo_chat_messages`).
- **OpenStreetMap (`flutter_map`)** y **Open-Meteo** (sin costo ni API key).

## Ejecución rápida
```powershell
flutter pub get
flutter analyze
flutter test
flutter run
```
El esquema de base de datos con políticas RLS y Realtime está en [`docs/supabase_schema.sql`](docs/supabase_schema.sql).

---

## Verificación

| Funcionalidad | Escenario | Cómo lo probé | Resultado | Evidencia |
| :--- | :--- | :--- | :--- | :--- |
| **Roles predefinidos** | Selección de rol sin login | Abrí la app en el celular Android (`2602DPT53G`) verificando conexión a Supabase (`CNT_chimborazo`) y selección entre Andinista y Rescatista. | La app inicia sin autenticación, muestra ambos roles quemados y conecta correctamente a Supabase. | ![Selector de roles](docs/evidencias/01_selector_roles.png) |
| **Lectura de sensor y simulador** | Lectura en vivo con pastilla `REAL / SIMULADO` y cambio fuera de la pantalla | Entré al rol Andinista, activé el interruptor del simulador y moví el control deslizante a `14.5 m/s²`. También ejecuté la prueba automatizada Gherkin 1 y 2. | La lectura se actualiza en vivo, la pastillita cambia a `MODO SIMULADO` y la pantalla mantiene la misma fuente unificada sin lógica condicional. | ![Andinista y simulador](docs/evidencias/02_andinista_simulador.png) |
| **Detección de caída y tiempo de gracia (20s)** | Posible caída (real o simulada) y botón *"Estoy bien"* | Disparé una caída con el simulador (`> 20 m/s²`) para activar la cuenta regresiva de 20s y luego presioné **"ESTOY BIEN"** (y probé también el vencimiento sin respuesta en el test Gherkin 4). | Se abre el conteo de 20 segundos sin alertar aún al rescatista; al tocar *"Estoy bien"* cancela la alarma (`0` alertas emitidas) y publica aviso del sistema en el chat. | ![Cuenta regresiva 20s](docs/evidencias/03_caida_gracia_20s.png) |
| **Chat en vivo persistente** | Historial ordenado y distinción de remitentes y mensajes de sistema | Abrí la pestaña de chat tras confirmar *"Estoy bien"*, cerré y volví a abrir la app y ejecuté el test Gherkin 6. | Los mensajes se conservan en Supabase en orden cronológico, llegan sin recargar y distinguen claramente andinista, rescatista y sistema. | ![Chat en vivo](docs/evidencias/04_chat_en_vivo.png) |
| **Mapa en vivo (15s), permisos GPS y clima Open-Meteo** | Rastreo en OpenStreetMap, temperatura/viento y manejo seguro de permisos | Compartí la ubicación real desde el Andinista (guardada en `chimborazo_locations`), verifiqué el mensaje de seguridad al denegar permiso en test Gherkin 5 y abrí la vista del Rescatista. | El mapa OpenStreetMap muestra el marcador en vivo del andinista junto a los refugios y la tarjeta actualiza temperatura (°C) y viento (km/h) desde Open-Meteo sin cierres inesperados. | ![Mapa y clima Rescatista](docs/evidencias/05_rescatista_mapa_clima.png) |
