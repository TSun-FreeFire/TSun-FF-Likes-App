import 'dart:async';
import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

const String kDefaultBaseUrl = 'https://likes.tsunstudio.cyou';
const List<String> kServers = ['PK', 'IND', 'BR', 'US', 'SAC', 'NA', 'BD', 'RU'];

class ApiException implements Exception {
  final int status;
  final String message;
  ApiException(this.status, this.message);
  bool get isAuth => status == 401;
  @override
  String toString() => message;
}

class ApiClient {
  static final ApiClient instance = ApiClient._();
  ApiClient._();
  final _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );
  String baseUrl = kDefaultBaseUrl;
  String? _cookie;
  void Function()? onUnauthorized;

  String get cookieHeader => _cookie ?? '';
  Uri uri(String path, [Map<String, String>? q]) {
    var b = baseUrl.trim();
    if (b.endsWith('/')) b = b.substring(0, b.length - 1);
    final u = Uri.parse(b + path);
    return q == null ? u : u.replace(queryParameters: q);
  }

  String avatarUrl(String uid) => uri('/player-avatar/$uid').toString();

  Future<void> loadPersisted() async {
    baseUrl = await _storage.read(key: 'base_url') ?? kDefaultBaseUrl;
    _cookie = await _storage.read(key: 'session_cookie');
  }

  Future<void> setBaseUrl(String v) async {
    baseUrl = v.trim().isEmpty ? kDefaultBaseUrl : v.trim();
    await _storage.write(key: 'base_url', value: baseUrl);
  }

  Future<void> _saveCookie(String? c) async {
    _cookie = c;
    if (c == null || c.isEmpty) {
      await _storage.delete(key: 'session_cookie');
    } else {
      await _storage.write(key: 'session_cookie', value: c);
    }
  }

  bool get hasSession => _cookie != null && _cookie!.isNotEmpty;

  Map<String, String> _headers({bool json = false, bool acceptJson = true}) {
    final h = <String, String>{};
    if (acceptJson) h['Accept'] = 'application/json';
    if (json) h['Content-Type'] = 'application/json';
    if (hasSession) h['Cookie'] = _cookie!;
    return h;
  }

  String? _extractCookie(http.Response r) {
    final raw = r.headers['set-cookie'];
    if (raw == null || raw.isEmpty) return null;
    // Flask session cookie is first; keep name=value pairs.
    final parts = raw.split(',');
    final cookies = <String>[];
    for (final p in parts) {
      final seg = p.trim().split(';').first.trim();
      if (seg.contains('=') && !seg.startsWith('Expires')) cookies.add(seg);
    }
    // Simpler robust path: take first cookie pair if it looks like session.
    if (cookies.isNotEmpty) return cookies.join('; ');
    return raw.split(';').first;
  }

  Future<dynamic> _send(Future<http.Response> Function() fn,
      {bool authCheck = true}) async {
    http.Response r;
    try {
      r = await fn().timeout(const Duration(seconds: 45));
    } on TimeoutException {
      throw ApiException(0, 'Request timed out. Check your connection and retry.');
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(0, 'Network error. Check your connection and retry.');
    }
    if (r.statusCode == 401 && authCheck) {
      await _saveCookie(null);
      onUnauthorized?.call();
      throw ApiException(401, 'Session expired. Please log in again.');
    }
    if (r.statusCode == 429) {
      throw ApiException(429, _errMsg(r, 'Too many requests / daily limit reached. Try again later.'));
    }
    if (r.statusCode >= 400) {
      throw ApiException(r.statusCode, _errMsg(r, 'Request failed (${r.statusCode})'));
    }
    if (r.body.isEmpty) return <String, dynamic>{};
    try {
      return jsonDecode(r.body);
    } catch (_) {
      return r.body;
    }
  }

  String _errMsg(http.Response r, String fallback) {
    try {
      final d = jsonDecode(r.body);
      if (d is Map && d['error'] != null) return d['error'].toString();
      if (d is Map && d['detail'] != null) return d['detail'].toString();
    } catch (_) {}
    return fallback;
  }

  Future<dynamic> getJson(String path, {Map<String, String>? q}) =>
      _send(() => http.get(uri(path, q), headers: _headers()));

  Future<dynamic> postJson(String path, [Map<String, dynamic>? body]) => _send(
      () => http.post(uri(path),
          headers: _headers(json: true),
          body: body == null ? '{}' : jsonEncode(body)));

  Future<dynamic> patchJson(String path, Map<String, dynamic> body) => _send(
      () => http.patch(uri(path),
          headers: _headers(json: true), body: jsonEncode(body)));

  Future<dynamic> deleteJson(String path, {Map<String, String>? q}) =>
      _send(() => http.delete(uri(path, q), headers: _headers()));

  Future<String> getText(String path) async {
    final r = await _send(
        () => http.get(uri(path), headers: _headers(acceptJson: false)));
    return r.toString();
  }

  /// Form login. Success = server redirects (302) to / and sets session cookie.
  /// http package does not follow POST redirects automatically in a way that
  /// preserves cookies, so we use a manual request with followRedirects=false.
  Future<void> login(String username, String password) async {
    final client = http.Client();
    try {
      final req = http.Request('POST', uri('/login'));
      req.followRedirects = false;
      req.headers['Content-Type'] = 'application/x-www-form-urlencoded';
      req.bodyFields = {'username': username, 'password': password};
      final streamed = await client
          .send(req)
          .timeout(const Duration(seconds: 30));
      final resp = await http.Response.fromStream(streamed);
      if (resp.statusCode == 429) {
        throw ApiException(429, 'Too many login attempts. Wait a few minutes and try again.');
      }
      final cookie = _extractCookie(resp);
      final isRedirect = resp.statusCode >= 300 && resp.statusCode < 400;
      if ((isRedirect || resp.statusCode == 200) && cookie != null && cookie.isNotEmpty) {
        // Verify session actually works.
        await _saveCookie(cookie);
        try {
          await getJson('/api/status');
          return;
        } catch (_) {
          await _saveCookie(null);
          throw ApiException(401, 'Invalid username or password.');
        }
      }
      await _saveCookie(null);
      if (resp.statusCode == 401) {
        throw ApiException(401, 'Invalid username or password.');
      }
      throw ApiException(resp.statusCode, 'Login failed. Check username and password.');
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException(0, 'Login timed out. Check your connection and retry.');
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(0, 'Network error during login.');
    } finally {
      client.close();
    }
  }

  Future<void> logout() async {
    try {
      await http
          .get(uri('/logout'), headers: _headers(acceptJson: false))
          .timeout(const Duration(seconds: 15));
    } catch (_) {}
    await _saveCookie(null);
  }

  Future<bool> checkSession() async {
    if (!hasSession) return false;
    try {
      await getJson('/api/status');
      return true;
    } catch (_) {
      return false;
    }
  }
}

// ---------- defensive helpers ----------
int asInt(dynamic v, [int d = 0]) {
  if (v == null) return d;
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse(v.toString()) ?? d;
}

double asDouble(dynamic v, [double d = 0]) {
  if (v == null) return d;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString()) ?? d;
}

String asStr(dynamic v, [String d = '']) =>
    v == null ? d : v.toString();

bool asBool(dynamic v) {
  if (v is bool) return v;
  if (v is num) return v != 0;
  final s = v?.toString().toLowerCase();
  return s == 'true' || s == '1' || s == 'yes';
}

String fmtNum(int n) {
  final s = n.abs().toString();
  final buf = StringBuffer();
  if (n < 0) buf.write('-');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
    buf.write(s[i]);
  }
  return buf.toString();
}

String fmtTs(dynamic ts) {
  final v = asDouble(ts);
  if (v <= 0) return '—';
  final dt = DateTime.fromMillisecondsSinceEpoch((v * 1000).toInt());
  String two(int x) => x.toString().padLeft(2, '0');
  return '${dt.year}-${two(dt.month)}-${two(dt.day)} ${two(dt.hour)}:${two(dt.minute)}';
}

String fmtUptime(num s) {
  final d = Duration(seconds: s.toInt());
  if (d.inDays > 0) return '${d.inDays}d ${d.inHours % 24}h';
  if (d.inHours > 0) return '${d.inHours}h ${d.inMinutes % 60}m';
  return '${d.inMinutes}m';
}
