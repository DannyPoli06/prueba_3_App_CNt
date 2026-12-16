import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/contracts.dart';
import '../../domain/models.dart';

class RepositorioClimaOpenMeteo implements WeatherRepository {
  RepositorioClimaOpenMeteo({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;
  static const Duration _timeout = Duration(seconds: 10);

  @override
  Future<WeatherSnapshot> fetchWeather({
    required double latitude,
    required double longitude,
  }) async {
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': latitude.toStringAsFixed(5),
      'longitude': longitude.toStringAsFixed(5),
      'current': 'temperature_2m,wind_speed_10m,weather_code',
      'timezone': 'auto',
    });

    final respuesta = await _client.get(uri).timeout(_timeout);
    if (respuesta.statusCode < 200 || respuesta.statusCode >= 300) {
      throw Exception('Open-Meteo respondió con código ${respuesta.statusCode}');
    }

    final json = jsonDecode(respuesta.body) as Map<String, dynamic>;
    final actual = json['current'] as Map<String, dynamic>?;
    if (actual == null) {
      throw Exception('Respuesta de clima incompleta desde Open-Meteo.');
    }

    final codigo = (actual['weather_code'] as num?)?.toInt() ?? 0;
    return WeatherSnapshot(
      temperatureC: (actual['temperature_2m'] as num?)?.toDouble() ?? 0.0,
      windSpeedKmh: (actual['wind_speed_10m'] as num?)?.toDouble() ?? 0.0,
      weatherCode: codigo,
      description: _describirCodigoWmo(codigo),
      latitude: latitude,
      longitude: longitude,
      fetchedAt: DateTime.now(),
    );
  }

  String _describirCodigoWmo(int codigo) {
    if (codigo == 0) return 'Despejado';
    if (codigo == 1 || codigo == 2) return 'Parcialmente nublado';
    if (codigo == 3) return 'Nublado';
    if (codigo == 45 || codigo == 48) return 'Neblina densa';
    if (codigo >= 51 && codigo <= 57) return 'Llovizna';
    if (codigo >= 61 && codigo <= 67) return 'Lluvia';
    if (codigo >= 71 && codigo <= 77) return 'Nieve / Granizo';
    if (codigo >= 80 && codigo <= 82) return 'Chubascos';
    if (codigo >= 85 && codigo <= 86) return 'Nevada intensa';
    if (codigo >= 95) return 'Tormenta eléctrica';
    return 'Condición variable';
  }

  @override
  void dispose() {
    _client.close();
  }
}