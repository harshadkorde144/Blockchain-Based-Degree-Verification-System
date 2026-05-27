// lib/services/api_service.dart

import 'dart:convert';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';

class ApiService {
  // ── Token helpers
  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  static Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token);
  }

  static Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
  }

  static Map<String, String> _headers({String? token}) {
    final h = {'Content-Type': 'application/json'};
    if (token != null) h['Authorization'] = 'Bearer $token';
    return h;
  }

  // ── Auth
  static Future<Map<String, dynamic>> login(String username, String password) async {
    final res = await http.post(
      Uri.parse(ApiConfig.login),
      headers: _headers(),
      body: jsonEncode({'username': username, 'password': password}),
    );
    return jsonDecode(res.body);
  }

  static Future<Map<String, dynamic>> register(String username, String password) async {
    final res = await http.post(
      Uri.parse(ApiConfig.register),
      headers: _headers(),
      body: jsonEncode({'username': username, 'password': password, 'role': 'issuer'}),
    );
    return jsonDecode(res.body);
  }

  // ── Public Stats
  static Future<Map<String, dynamic>> getPublicStats() async {
    final res = await http.get(Uri.parse(ApiConfig.publicStats));
    return jsonDecode(res.body);
  }

  // ── Announcements
  static Future<List<dynamic>> getAnnouncements() async {
    final res = await http.get(Uri.parse(ApiConfig.announcements));
    final data = jsonDecode(res.body);
    return data['announcements'] ?? [];
  }

  // ── Verify Certificate by hash
  static Future<Map<String, dynamic>> verifyCertificate(String hash) async {
    final res = await http.get(Uri.parse('${ApiConfig.verifyCert}/$hash'));
    return jsonDecode(res.body);
  }

  // ── Issue Certificate
  static Future<Map<String, dynamic>> issueCertificate({
    required String filename,
    required String studentName,
    required String courseName,
    required String hash,
    required String token,
  }) async {
    final res = await http.post(
      Uri.parse(ApiConfig.issueCert),
      headers: _headers(token: token),
      body: jsonEncode({
        'filename': filename,
        'studentName': studentName,
        'courseName': courseName,
        'hash': hash,
      }),
    );
    return jsonDecode(res.body);
  }

  // ── Certificate List
  static Future<List<dynamic>> getCertificateList(String token) async {
    final res = await http.get(
      Uri.parse(ApiConfig.certList),
      headers: _headers(token: token),
    );
    final data = jsonDecode(res.body);
    return data['certificates'] ?? [];
  }

  // ── Certificate Stats
  static Future<Map<String, dynamic>> getCertificateStats(String token) async {
    final res = await http.get(
      Uri.parse(ApiConfig.certStats),
      headers: _headers(token: token),
    );
    return jsonDecode(res.body);
  }

  // ── User List (institutions)
  static Future<List<dynamic>> getUserList(String token) async {
    final res = await http.get(
      Uri.parse(ApiConfig.userList),
      headers: _headers(token: token),
    );
    final data = jsonDecode(res.body);
    return data['users'] ?? [];
  }

  // ── SHA-256 hash from bytes
  static String computeSha256(Uint8List bytes) {
    final digest = sha256.convert(bytes);
    return digest.toString();
  }
  // ── PDF URL helper
  static String pdfUrl(String path) {
    return 'http://10.0.2.2:5001$path';
  }
}