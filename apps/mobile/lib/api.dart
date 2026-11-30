import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiException implements Exception {
  ApiException(this.message);
  final String message;
  @override
  String toString() => message;
}

class TravelApi {
  TravelApi({required this.baseUrl, this.cookie = ''});

  String baseUrl;
  String cookie;

  static const _baseKey = 'tb_base';
  static const _cookieKey = 'tb_cookie';

  static Future<TravelApi> load() async {
    final prefs = await SharedPreferences.getInstance();
    return TravelApi(
      baseUrl: prefs.getString(_baseKey) ?? 'https://travel-buddy-tau-peach.vercel.app',
      cookie: prefs.getString(_cookieKey) ?? '',
    );
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_baseKey, baseUrl);
    await prefs.setString(_cookieKey, cookie);
  }

  Future<void> clearSession() async {
    cookie = '';
    await save();
  }

  Uri _uri(String path) {
    final root = baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;
    return Uri.parse('$root$path');
  }

  Future<void> signIn(String email, String password) async {
    final client = HttpClient();
    try {
      final request = await client.postUrl(_uri('/api/auth/sign-in/email'));
      request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      request.headers.set('origin', _origin());
      request.add(utf8.encode(jsonEncode({'email': email, 'password': password})));
      final response = await request.close();
      final body = await response.transform(utf8.decoder).join();
      final cookies = response.headers[HttpHeaders.setCookieHeader] ?? const <String>[];
      if (response.statusCode >= 400) {
        throw ApiException(_errorMessage(body, 'The email or password was not accepted.'));
      }
      if (cookies.isEmpty) {
        throw ApiException('Sign-in did not start a session.');
      }
      cookie = cookies.map((item) => item.split(';').first).join('; ');
      await save();
    } on SocketException {
      throw ApiException('The server could not be reached.');
    } finally {
      client.close();
    }
  }

  Future<void> signUp(String name, String email, String password) async {
    final client = HttpClient();
    try {
      final request = await client.postUrl(_uri('/api/auth/sign-up/email'));
      request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      request.headers.set('origin', _origin());
      request.add(utf8.encode(jsonEncode({'name': name, 'email': email, 'password': password})));
      final response = await request.close();
      final body = await response.transform(utf8.decoder).join();
      if (response.statusCode >= 400) {
        throw ApiException(_errorMessage(body, 'The account was not created.'));
      }
    } on SocketException {
      throw ApiException('The server could not be reached.');
    } finally {
      client.close();
    }
  }

  Future<Map<String, dynamic>> getJson(String path) async {
    final response = await http.get(_uri(path), headers: _headers());
    if (response.statusCode == 401) {
      throw ApiException('Sign in first.');
    }
    if (response.statusCode >= 400) {
      throw ApiException(_errorMessage(response.body, 'The request failed.'));
    }
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<void> postJson(String path, Map<String, dynamic> body) async {
    final response = await http.post(
      _uri(path),
      headers: {..._headers(), HttpHeaders.contentTypeHeader: 'application/json'},
      body: jsonEncode(body),
    );
    if (response.statusCode >= 400) {
      throw ApiException(_errorMessage(response.body, 'That did not save.'));
    }
  }

  Future<void> patchJson(String path, Map<String, dynamic> body) async {
    final response = await http.patch(
      _uri(path),
      headers: {..._headers(), HttpHeaders.contentTypeHeader: 'application/json'},
      body: jsonEncode(body),
    );
    if (response.statusCode >= 400) {
      throw ApiException(_errorMessage(response.body, 'That did not save.'));
    }
  }

  Future<void> delete(String path) async {
    final response = await http.delete(_uri(path), headers: _headers());
    if (response.statusCode >= 400) {
      throw ApiException(_errorMessage(response.body, 'That did not save.'));
    }
  }

  Future<void> upload(String path, String field, String filename, List<int> bytes, String contentType, Map<String, String> fields) async {
    final request = http.MultipartRequest('POST', _uri(path));
    request.headers.addAll(_headers());
    request.fields.addAll(fields);
    request.files.add(http.MultipartFile.fromBytes(field, bytes, filename: filename, contentType: MediaType.parse(contentType)));
    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);
    if (response.statusCode >= 400) {
      throw ApiException(_errorMessage(response.body, 'The file was not saved.'));
    }
  }

  Future<List<int>> getBytes(String path) async {
    final response = await http.get(_uri(path), headers: _headers());
    if (response.statusCode >= 400) {
      throw ApiException('The file could not be opened.');
    }
    return response.bodyBytes;
  }

  Map<String, String> _headers() {
    return {
      HttpHeaders.acceptHeader: 'application/json',
      if (cookie.isNotEmpty) HttpHeaders.cookieHeader: cookie,
    };
  }

  String _origin() {
    final uri = Uri.parse(baseUrl);
    return '${uri.scheme}://${uri.host}${uri.hasPort ? ':${uri.port}' : ''}';
  }

  String _errorMessage(String body, String fallback) {
    try {
      final payload = jsonDecode(body);
      if (payload is Map) {
        final error = payload['error'];
        if (error is String && error.isNotEmpty) return error;
        if (error is Map && error['message'] is String) return error['message'] as String;
        if (payload['message'] is String) return payload['message'] as String;
      }
    } catch (_) {}
    return fallback;
  }
}
