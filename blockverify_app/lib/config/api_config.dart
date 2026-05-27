// lib/config/api_config.dart
//
// ⚠️  IMPORTANT: Yahan apna backend URL set karo
//
// Agar local PC pe test kar rahe ho (USB debug / emulator):
//   Android Emulator  →  http://10.0.2.2:5001
//   Real device (USB) →  http://192.168.x.x:5001  (apna PC ka local IP)
//   Web/Production    →  https://yourserver.com
//
// Apna PC ka local IP janane ke liye:
//   Windows: cmd → ipconfig → IPv4 Address

class ApiConfig {
  // 👇 YAHAN APNA IP DAALO
  static const String baseUrl = 'http://10.229.1.46:5001';

  // API Endpoints
  static const String login = '$baseUrl/api/auth/login';
  static const String register = '$baseUrl/api/auth/register';
  static const String userList = '$baseUrl/api/auth/list';

  static const String issueCert = '$baseUrl/api/certificate/issue';
  static const String verifyCert = '$baseUrl/api/certificate/verify';
  static const String certList = '$baseUrl/api/certificate/list';
  static const String certStats = '$baseUrl/api/certificate/stats';
  static const String publicStats = '$baseUrl/api/public/stats';
  static const String announcements = '$baseUrl/api/announcements';
}