import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../data/cities.dart';

class WeatherException implements Exception {
  final String message;
  WeatherException(this.message);
  @override
  String toString() => message;
}

class DayForecast {
  final DateTime date;
  final int code;
  final double max;
  final double min;
  const DayForecast(this.date, this.code, this.max, this.min);
}

class ForecastData {
  final double temperature;
  final double windSpeed;
  final int code;
  final List<DayForecast> days;
  const ForecastData(this.temperature, this.windSpeed, this.code, this.days);
}

/// Prakiraan 7 hari langsung dari Open-Meteo (tanpa API key).
class WeatherService {
  static Future<ForecastData> fetch(City city) async {
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': '${city.lat}',
      'longitude': '${city.lon}',
      'current': 'temperature_2m,weather_code,wind_speed_10m',
      'daily': 'weather_code,temperature_2m_max,temperature_2m_min',
      'timezone': 'auto',
      'forecast_days': '7',
    });
    try {
      final res = await http.get(uri).timeout(const Duration(seconds: 20));
      if (res.statusCode != 200) {
        throw WeatherException('Layanan cuaca sedang bermasalah (${res.statusCode}).');
      }
      final json = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      final cur = json['current'] as Map<String, dynamic>;
      final daily = json['daily'] as Map<String, dynamic>;
      final times = (daily['time'] as List).cast<String>();
      final codes = daily['weather_code'] as List;
      final maxs = daily['temperature_2m_max'] as List;
      final mins = daily['temperature_2m_min'] as List;
      final days = List<DayForecast>.generate(
        times.length,
        (i) => DayForecast(
          DateTime.parse(times[i]),
          (codes[i] as num).toInt(),
          (maxs[i] as num).toDouble(),
          (mins[i] as num).toDouble(),
        ),
      ).take(7).toList();
      return ForecastData(
        (cur['temperature_2m'] as num).toDouble(),
        (cur['wind_speed_10m'] as num).toDouble(),
        (cur['weather_code'] as num).toInt(),
        days,
      );
    } on WeatherException {
      rethrow;
    } on TimeoutException {
      throw WeatherException('Layanan cuaca tidak merespons. Coba lagi.');
    } catch (_) {
      throw WeatherException('Gagal mengambil data cuaca. Periksa koneksi internet.');
    }
  }
}