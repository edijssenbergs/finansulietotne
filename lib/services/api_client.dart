import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/subscription.dart';
import 'package:flutter/foundation.dart';
import '../models/email_suggestion.dart';

// Kļūda ar lietotājam saprotamu tekstu
class ApiException implements Exception {
  final String message;
  final bool unauthorized;
  const ApiException(this.message, {this.unauthorized = false});

  @override
  String toString() => message;
}

// Sarunas ar Laravel serveri
class ApiClient {
  // Chrome un Windows: 127.0.0.1 (Android emulatoram vajadzēs 10.0.2.2)
    static const String baseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://127.0.0.1:8000/api',
  );

  static const String _tokenKey = 'auth_token';

  // Pieteikšanās tokens
  static String? token;
  // Paziņo ekrāniem, ka abonementu saraksts ir mainījies un jāielādē no jauna
  static final ValueNotifier<int> subscriptionsChanged = ValueNotifier<int>(0);
  static Map<String, String> get _headers => {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  // Ielādē saglabāto tokenu (lietotnes startā)
  static Future<void> loadToken() async {
    final prefs = await SharedPreferences.getInstance();
    token = prefs.getString(_tokenKey);
  }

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
      throw const ApiException(
        'Sesija beigusies. Piesakies vēlreiz.',
        unauthorized: true,
      );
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
      await _saveToken(res.body);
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
      await _saveToken(res.body);
      return;
    }
    if (res.statusCode == 422) {
      throw const ApiException('Nepareizs e-pasts vai parole.');
    }
    throw const ApiException('Servera kļūda. Mēģini vēlreiz.');
  }

  // S-12: iziet (serverī un ierīcē)
  static Future<void> logout() async {
    try {
      await _request('POST', '/logout');
    } catch (_) {
      // Ja servera nav, vienalga izrakstām ierīcē
    }
    token = null;
    sharedSubscriptions.clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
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
    // VDAR: lejupielādēt savus datus (JSON teksts)
  static Future<String> exportData() async {
    final res = await _request('GET', '/account/export');
    _check(res);
    final data = jsonDecode(utf8.decode(res.bodyBytes));
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  // VDAR: dzēst kontu un visus datus
  static Future<void> deleteAccount() async {
    final res = await _request('DELETE', '/account');
    _check(res);
    token = null;
    sharedSubscriptions.clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }
    // S-04: pieprasīt paroles atjaunošanas kodu
  static Future<void> requestPasswordReset(String email) async {
    final res = await _request('POST', '/forgot-password', body: {
      'email': email,
    });
    if (res.statusCode == 200) return;
    if (res.statusCode == 422) {
      throw const ApiException('Ievadi derīgu e-pastu.');
    }
    if (res.statusCode == 429) {
      throw const ApiException('Pārāk daudz mēģinājumu. Pamēģini pēc minūtes.');
    }
    throw const ApiException('Servera kļūda. Mēģini vēlreiz.');
  }

  // S-04: nomainīt paroli ar kodu
  static Future<void> resetPassword(
    String email,
    String code,
    String password,
    String confirmation,
  ) async {
    final res = await _request('POST', '/reset-password', body: {
      'email': email,
      'code': code,
      'password': password,
      'password_confirmation': confirmation,
    });
    if (res.statusCode == 200) return;
    if (res.statusCode == 422) {
      if (_errors(res.body).containsKey('password')) {
        throw const ApiException(
          'Parole nav derīga (vismaz 8 simboli, abām jāsakrīt).',
        );
      }
      throw const ApiException('Kods nav derīgs vai ir beidzies.');
    }
    if (res.statusCode == 429) {
      throw const ApiException('Pārāk daudz mēģinājumu. Pamēģini pēc minūtes.');
    }
    throw const ApiException('Servera kļūda. Mēģini vēlreiz.');
  }
    // Mans profils: pašreizējais e-pasts
  static Future<String> fetchEmail() async {
    final res = await _request('GET', '/user');
    _check(res);
    final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    return data['email'] as String;
  }

  // Mans profils: nomainīt e-pastu
  static Future<void> updateEmail(String email) async {
    final res = await _request('PUT', '/account/email', body: {
      'email': email,
    });
    if (res.statusCode == 422) {
      throw const ApiException('Šis e-pasts nav derīgs vai jau tiek izmantots.');
    }
    _check(res);
  }

  // Mans profils: nomainīt paroli
  static Future<void> changePassword(
    String current,
    String password,
    String confirmation,
  ) async {
    final res = await _request('PUT', '/account/password', body: {
      'current_password': current,
      'password': password,
      'password_confirmation': confirmation,
    });
    if (res.statusCode == 422) {
      if (_errors(res.body).containsKey('current_password')) {
        throw const ApiException('Esošā parole nav pareiza.');
      }
      throw const ApiException(
        'Jaunā parole nav derīga (vismaz 8 simboli, abām jāsakrīt).',
      );
    }
    _check(res);
  }
    // E-pasta ieteikumi: personīgā adrese
  static Future<String> fetchInboxAddress() async {
    final res = await _request('GET', '/inbox');
    _check(res);
    final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    return data['address'] as String;
  }

  // E-pasta ieteikumi: neapstiprinātie ieteikumi
  static Future<List<EmailSuggestion>> fetchSuggestions() async {
    final res = await _request('GET', '/suggestions');
    _check(res);
    final list = jsonDecode(utf8.decode(res.bodyBytes)) as List<dynamic>;
    return list
        .map((e) => EmailSuggestion.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static String _dateString(DateTime d) {
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year.toString().padLeft(4, '0')}-$m-$day';
  }

  // E-pasta ieteikumi: apstiprināt (ar iespēju labot laukus)
  static Future<void> acceptSuggestion(
    int id, {
    String? name,
    double? amount,
    DateTime? nextPayment,
    String? category,
    int? remindDays,
  }) async {
    final body = <String, dynamic>{
      if (name != null) 'name': name,
      if (amount != null) 'amount': amount,
      if (nextPayment != null) 'next_payment': _dateString(nextPayment),
      if (category != null) 'category': category,
      if (remindDays != null) 'remind_days_before': remindDays,
    };
    final res = await _request('POST', '/suggestions/$id/accept', body: body);
    if (res.statusCode == 422) {
      throw const ApiException('Pārbaudi nosaukumu, summu un datumu.');
    }
    if (res.statusCode == 404) {
      throw const ApiException('Šis ieteikums vairs nav pieejams.');
    }
    _check(res);
    subscriptionsChanged.value++;
  }

  // E-pasta ieteikumi: noraidīt
  static Future<void> rejectSuggestion(int id) async {
    final res = await _request('POST', '/suggestions/$id/reject');
    if (res.statusCode == 404) {
      throw const ApiException('Šis ieteikums vairs nav pieejams.');
    }
    _check(res);
  }
  static Future<void> _saveToken(String body) async {
    final data = jsonDecode(body) as Map<String, dynamic>;
    token = data['token'] as String?;
    if (token != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tokenKey, token!);
    }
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