// lib/main.dart

import 'package:flutter/material.dart';
import 'config/app_theme.dart';

// Screens
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/admin_screen.dart';
import 'screens/student_screen.dart';
import 'screens/degrees_screen.dart';
import 'screens/blockchain_screen.dart';
import 'screens/institutions_screen.dart';
// ❌ dashboard_screen import hata diya (conflict avoid)

void main() {
  runApp(const BlockVerifyApp());
}

class BlockVerifyApp extends StatelessWidget {
  const BlockVerifyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BlockVerify',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,

      initialRoute: '/',

      routes: {
        '/': (ctx) => const HomeScreen(),
        '/login': (ctx) => const LoginScreen(),
        '/register': (ctx) => const RegisterScreen(),
        '/admin': (ctx) => const AdminScreen(),

        // ❗ const hata diya (important)
        '/student': (ctx) => StudentScreen(),

        '/degrees': (ctx) => const DegreesScreen(),
        '/blockchain': (ctx) => const BlockchainScreen(),
        '/institutions': (ctx) => const InstitutionsScreen(),

        // dashboard ko home se map kiya
        '/dashboard': (ctx) => const HomeScreen(),
      },
    );
  }
}