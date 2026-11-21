import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/subscription.dart';

// Kļūda ar lietotājam saprotamu tekstu
class ApiException implements Exception {
  final String message;
  const ApiException(this.message);

  @override
  String toString() => message;
}

// Sarunas ar Laravel serveri
class ApiClient {
  // Chrome un Windows: 127.0.0.1 (Android emulatoram vajadzēs 10.0.2.2)
  static const String baseUrl = 'http://127.0.0.1:8000/api';

  // Pieteikšanās tokens (pagaidām tikai atmiņā)
  static String? token;

  static Map<String, String> get _headers => {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  // Viens vispārīgs pieprasījums
  static Future<http.Response> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    try {
      final request = http.Request(method, Uri.parse('$baseUrl$path'))
        ..headers.addAll(_headers);
      if (body != null) request.body = jsonEncode(body);
      final streamed =
          await request.send().timeout(const Duration(seconds: 10));
      return await http.Response.fromStream(streamed);
    } catch (_) {
      throw const ApiException(
        'Neizdevās pieslēgties serverim. Pārbaudi savienojumu.',
      );
    }
  }

  // Pārbauda atbildes kodu
  static void _check(http.Response res) {
    if (res.statusCode == 200 || res.statusCode == 201) return;
    if (res.statusCode == 401) {
      throw const ApiException('Sesija beigusies. Piesakies vēlreiz.');
    }
    if (res.statusCode == 422) {
      throw const ApiException('Ievadītie dati nav derīgi.');
    }
    throw const ApiException('Servera kļūda. Mēģini vēlreiz.');
  }

  // S-02: reģistrācija
  static Future<void> register(
    String email,
    String password,
    String confirmation,
  ) async {
    final res = await _request('POST', '/register', body: {
      'email': email,
      'password': password,
      'password_confirmation': confirmation,
    });

    if (res.statusCode == 201) {
      _saveToken(res.body);
      return;
    }
    if (res.statusCode == 422) {
      if (_errors(res.body).containsKey('email')) {
        throw const ApiException(
          'Šis e-pasts nav derīgs vai jau ir reģistrēts.',
        );
      }
      throw const ApiException(
        'Parole nav derīga (vismaz 8 simboli, abām jāsakrīt).',
      );
    }
    throw const ApiException('Servera kļūda. Mēģini vēlreiz.');
  }

  // S-03: pieteikšanās
  static Future<void> login(String email, String password) async {
    final res = await _request('POST', '/login', body: {
      'email': email,
      'password': password,
    });

    if (res.statusCode == 200) {
      _saveToken(res.body);
      return;
    }
    if (res.statusCode == 422) {
      throw const ApiException('Nepareizs e-pasts vai parole.');
    }
    throw const ApiException('Servera kļūda. Mēģini vēlreiz.');
  }

  // S-05: abonementu saraksts
  static Future<List<Subscription>> fetchSubscriptions() async {
    final res = await _request('GET', '/subscriptions');
    _check(res);
    final list = jsonDecode(res.body) as List<dynamic>;
    return list
        .map((e) => Subscription.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // S-07: pievienot abonementu
  static Future<Subscription> createSubscription(Subscription s) async {
    final res = await _request('POST', '/subscriptions', body: s.toJson());
    _check(res);
    return Subscription.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  // S-08: rediģēt abonementu
  static Future<Subscription> updateSubscription(Subscription s) async {
    final res = await _request(
      'PUT',
      '/subscriptions/${s.id}',
      body: s.toJson(),
    );
    _check(res);
    return Subscription.fromJson(jsonDecode(res.body) as Map<String, dynamic>)
        .copyWith(id: s.id);
  }

  // S-09: dzēst abonementu
  static Future<void> deleteSubscription(int id) async {
    final res = await _request('DELETE', '/subscriptions/$id');
    _check(res);
  }

  static void _saveToken(String body) {
    final data = jsonDecode(body) as Map<String, dynamic>;
    token = data['token'] as String?;
  }

  static Map<String, dynamic> _errors(String body) {
    try {
      final data = jsonDecode(body) as Map<String, dynamic>;
      return (data['errors'] as Map<String, dynamic>?) ?? {};
    } catch (_) {
      return {};
    }
  }
}