import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/models.dart';

class ApiException implements Exception {
  final String message;
  final int statusCode;
  final bool sessionExpired;
  ApiException(this.message, {this.statusCode = 0, this.sessionExpired = false});
  @override
  String toString() => message;
}

/// Penghubung ke server Node.js (server.js).
/// Emulator Android -> http://10.0.2.2:3000 | HP asli -> http://IP-LAPTOP:3000
class ApiService {
  ApiService._();
  static final ApiService instance = ApiService._();

  /// API key terdaftar di data/api-keys.json pada server.
  static const String apiKey = 'kel4-console-3c9a71d2';

  /// Alamat default disesuaikan dengan target:
  /// Web/Windows -> localhost, Android Emulator -> 10.0.2.2.
  static String get defaultBaseUrl {
    if (kIsWeb) return 'http://localhost:3000';
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:3000';
    }
    return 'http://localhost:3000';
  }

  String baseUrl = defaultBaseUrl;
  String? _token;
  AppUser? user;

  bool get loggedIn => _token != null && user != null;

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'x-api-key': apiKey,
        if (_token != null) 'Authorization': 'Bearer $_token',
      };

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, dynamic>? body,
  }) async {
    final uri = Uri.parse('$baseUrl$path').replace(queryParameters: query);
    try {
      late http.Response res;
      final timeout = const Duration(seconds: 20);
      switch (method) {
        case 'GET':
          res = await http.get(uri, headers: _headers).timeout(timeout);
          break;
        case 'POST':
          res = await http.post(uri, headers: _headers, body: jsonEncode(body ?? {})).timeout(timeout);
          break;
        case 'PUT':
          res = await http.put(uri, headers: _headers, body: jsonEncode(body ?? {})).timeout(timeout);
          break;
        case 'DELETE':
          res = await http.delete(uri, headers: _headers).timeout(timeout);
          break;
        default:
          throw ApiException('Method tidak didukung');
      }

      Map<String, dynamic> data = {};
      try {
        data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      } catch (_) {}

      if (res.statusCode >= 200 && res.statusCode < 300) return data;

      final msg = (data['message'] as String?) ?? 'Terjadi kesalahan (${res.statusCode})';
      final expired = res.statusCode == 401 &&
          _token != null &&
          RegExp('token', caseSensitive: false).hasMatch(msg);
      if (expired) logout();
      throw ApiException(msg, statusCode: res.statusCode, sessionExpired: expired);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException('Server tidak merespons. Periksa alamat server.');
    } catch (_) {
      throw ApiException('Gagal terhubung ke server di $baseUrl. Pastikan server berjalan.');
    }
  }

  Future<void> login(String username, String password) async {
    final data = await _send('POST', '/api/login',
        body: {'username': username, 'password': password});
    _token = data['token'] as String;
    user = AppUser.fromJson(data['user'] as Map<String, dynamic>);
  }

  void logout() {
    _token = null;
    user = null;
  }

  Future<List<EventModel>> getEvents() async {
    final data = await _send('GET', '/v2/events');
    return (data['data'] as List)
        .map((e) => EventModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> createEvent({
    required String name,
    required String location,
    required double latitude,
    required double longitude,
    required String date,
  }) async {
    await _send('POST', '/v2/events', body: {
      'name': name,
      'date': date,
      'location': {'name': location, 'latitude': latitude, 'longitude': longitude},
    });
  }

  Future<void> updateEvent(
    String id, {
    String? name,
    String? location,
    String? date,
    double? latitude,
    double? longitude,
  }) async {
    final loc = <String, dynamic>{
      if (location != null) 'name': location,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
    };
    await _send('PUT', '/v2/events/${Uri.encodeComponent(id)}', body: {
      if (name != null) 'name': name,
      if (date != null) 'date': date,
      if (loc.isNotEmpty) 'location': loc,
    });
  }

  Future<void> deleteEvent(String id) async {
    await _send('DELETE', '/v2/events/${Uri.encodeComponent(id)}');
  }
}
