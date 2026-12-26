import 'dart:convert';
import 'dart:io';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

class AhApiClient {
  AhApiClient({String? baseUrl})
      : baseUrl = (baseUrl ?? 'http://10.0.2.2:8000').replaceAll(RegExp(r'/$'), '');

  String baseUrl;
  final _storage = const FlutterSecureStorage();
  String? _token;

  Future<void> loadToken() async {
    _token = await _storage.read(key: 'ah_token');
    baseUrl = (await _storage.read(key: 'ah_server')) ?? baseUrl;
  }

  Future<void> setServer(String value) async {
    final parsed = Uri.tryParse(value.trim());
    if (parsed == null || !parsed.hasAuthority || !['http', 'https'].contains(parsed.scheme)) {
      throw Exception('رابط الخادم غير صحيح. استخدم http أو https.');
    }
    baseUrl = value.trim().replaceAll(RegExp(r'/$'), '');
    await _storage.write(key: 'ah_server', value: baseUrl);
  }

  Future<void> _saveToken(String token) async {
    _token = token;
    await _storage.write(key: 'ah_token', value: token);
  }

  Future<void> logoutLocal() async {
    _token = null;
    await _storage.delete(key: 'ah_token');
  }

  Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    if (_token != null) 'Authorization': 'Bearer $_token',
  };

  dynamic _decode(http.Response response) {
    dynamic body;
    try { body = response.body.isEmpty ? <String, dynamic>{} : jsonDecode(response.body); }
    on FormatException { body = <String, dynamic>{'detail': 'استجابة غير مفهومة من الخادم'}; }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final detail = body is Map ? (body['detail'] ?? 'حدث خطأ في الاتصال') : 'حدث خطأ في الاتصال';
      throw Exception('$detail (${response.statusCode})');
    }
    return body;
  }

  Future<http.Response> _get(String path) => http.get(Uri.parse('$baseUrl$path'), headers: _headers).timeout(const Duration(seconds: 35));
  Future<http.Response> _post(String path, Object body) => http.post(Uri.parse('$baseUrl$path'), headers: _headers, body: jsonEncode(body)).timeout(const Duration(seconds: 70));

  Future<void> register(String email, String password) async {
    _decode(await _post('/auth/register', {'email': email, 'password': password}));
    await login(email, password);
  }

  Future<void> login(String email, String password) async {
    final data = _decode(await _post('/auth/login', {'email': email, 'password': password})) as Map;
    await _saveToken(data['access_token'] as String);
  }

  Future<bool> validateSession() async {
    if (_token == null) return false;
    try { _decode(await _get('/me')); return true; }
    catch (_) { await logoutLocal(); return false; }
  }

  Future<Map<String, dynamic>> status() async => Map<String, dynamic>.from(_decode(await _get('/ai/status')));
  Future<List<Map<String, dynamic>>> conversations() async => List<Map<String, dynamic>>.from((_decode(await _get('/conversations')) as List).map((e) => Map<String, dynamic>.from(e)));
  Future<List<Map<String, dynamic>>> messages(int id) async => List<Map<String, dynamic>>.from((_decode(await _get('/conversations/$id/messages')) as List).map((e) => Map<String, dynamic>.from(e)));

  Future<Map<String, dynamic>> chat(String message, {int? conversationId}) async => Map<String, dynamic>.from(_decode(await _post('/chat', {'message': message, if (conversationId != null) 'conversation_id': conversationId})));

  Future<Map<String, dynamic>> analyzeImage(File file, {String question = 'اشرح لي محتوى الصورة.', int? conversationId}) async {
    final bytes = await file.readAsBytes();
    if (bytes.length > 8 * 1024 * 1024) throw Exception('حجم الصورة أكبر من 8 ميجابايت.');
    final path = file.path.toLowerCase();
    final mime = path.endsWith('.png') ? 'image/png' : (path.endsWith('.webp') ? 'image/webp' : 'image/jpeg');
    return Map<String, dynamic>.from(_decode(await _post('/vision/analyze', {
      'question': question, 'mime_type': mime, 'image_base64': base64Encode(bytes), if (conversationId != null) 'conversation_id': conversationId,
    })));
  }

  Future<void> renameConversation(int id, String title) async => _decode(await http.patch(Uri.parse('$baseUrl/conversations/$id'), headers: _headers, body: jsonEncode({'title': title})).timeout(const Duration(seconds: 25)));
  Future<void> deleteConversation(int id) async => _decode(await http.delete(Uri.parse('$baseUrl/conversations/$id'), headers: _headers).timeout(const Duration(seconds: 25)));

  Future<void> logout() async {
    try { await http.post(Uri.parse('$baseUrl/auth/logout'), headers: _headers).timeout(const Duration(seconds: 10)); } catch (_) {}
    await logoutLocal();
  }
}
