class AppUser {
  final int id;
  final String username;
  final String role;
  AppUser({required this.id, required this.username, required this.role});

  bool get isAdmin => role == 'admin';

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
        id: j['id'] as int,
        username: j['username'] as String,
        role: j['role'] as String,
      );
}

class WeatherAnalysis {
  final double temperature;
  final String temperatureUnit;
  final double windSpeed;
  final String windSpeedUnit;
  final String weatherDescription;
  final String safetyStatus;
  final String safetyLevel; // SAFE / WARNING / DANGER
  final String recommendation;

  WeatherAnalysis({
    required this.temperature,
    required this.temperatureUnit,
    required this.windSpeed,
    required this.windSpeedUnit,
    required this.weatherDescription,
    required this.safetyStatus,
    required this.safetyLevel,
    required this.recommendation,
  });

  /// Bentuk API v2: { available, temperatureC, windSpeedKmh, condition, safety{level,status,recommendation} }
  factory WeatherAnalysis.fromV2(Map<String, dynamic> j) {
    final safety = (j['safety'] as Map<String, dynamic>?) ?? {};
    return WeatherAnalysis(
      temperature: (j['temperatureC'] as num).toDouble(),
      temperatureUnit: '°C',
      windSpeed: (j['windSpeedKmh'] as num).toDouble(),
      windSpeedUnit: 'km/h',
      weatherDescription: j['condition'] as String? ?? '-',
      safetyStatus: safety['status'] as String? ?? '-',
      safetyLevel: safety['level'] as String? ?? 'SAFE',
      recommendation: safety['recommendation'] as String? ?? '',
    );
  }
}

class EventModel {
  final String id;
  final String name;
  final String location; // nama lokasi
  final double latitude;
  final double longitude;
  final String? address; // alamat dari Nominatim (null bila tidak tersedia)
  final String eventDate;
  final WeatherAnalysis? weather; // null bila Open-Meteo sedang tidak tersedia
  final String? weatherReason;
  final int participantCount;
  final String createdAt;

  EventModel({
    required this.id,
    required this.name,
    required this.location,
    required this.latitude,
    required this.longitude,
    required this.address,
    required this.eventDate,
    required this.weather,
    required this.weatherReason,
    required this.participantCount,
    required this.createdAt,
  });

  /// Bentuk API v2 (/v2/events)
  factory EventModel.fromJson(Map<String, dynamic> j) {
    final loc = j['location'] as Map<String, dynamic>;
    final addr = loc['address'] as Map<String, dynamic>?;
    final w = j['weather'] as Map<String, dynamic>?;
    final cuacaAda = w != null && w['available'] == true;
    return EventModel(
      id: j['id'] as String,
      name: j['name'] as String,
      location: loc['name'] as String,
      latitude: (loc['latitude'] as num).toDouble(),
      longitude: (loc['longitude'] as num).toDouble(),
      address: (addr != null && addr['available'] == true) ? addr['displayName'] as String? : null,
      eventDate: j['date'] as String,
      weather: cuacaAda ? WeatherAnalysis.fromV2(w!) : null,
      weatherReason: cuacaAda ? null : (w?['reason'] as String?),
      participantCount: (j['participantCount'] as num?)?.toInt() ?? 0,
      createdAt: j['createdAt'] as String? ?? '',
    );
  }
}
