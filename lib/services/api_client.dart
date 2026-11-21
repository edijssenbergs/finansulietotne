import 'dart:convert';
import 'package:http/http.dart' as http;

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

  static Future<http.Response> _post(
    String path,
    Map<String, dynamic> body,
  ) async {
    try {
      return await http
          .post(
            Uri.parse('$baseUrl$path'),
            headers: _headers,
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 10));
    } catch (_) {
      throw const ApiException(
        'Neizdevās pieslēgties serverim. Pārbaudi savienojumu.',
      );
    }
  }

  // S-02: reģistrācija
  static Future<void> register(
    String email,
    String password,
    String confirmation,
  ) async {
    final res = await _post('/register', {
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
    final res = await _post('/login', {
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