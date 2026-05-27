// lib/screens/register_screen.dart

import 'package:flutter/material.dart';
import '../config/app_theme.dart';
import '../services/api_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _usernameCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _loading = false;
  bool _showPassword = false;
  String? _error;
  String? _success;

  int _strength = 0;

  void _checkStrength(String password) {
    int s = 0;
    if (password.length >= 8) s++;
    if (password.contains(RegExp(r'[A-Z]'))) s++;
    if (password.contains(RegExp(r'[a-z]'))) s++;
    if (password.contains(RegExp(r'[0-9]'))) s++;
    if (password.contains(RegExp(r'[^A-Za-z0-9]'))) s++;
    setState(() => _strength = s);
  }

  Color get _strengthColor {
    if (_strength <= 1) return Colors.red;
    if (_strength <= 3) return Colors.orange;
    return Colors.green;
  }

  String get _strengthText {
    if (_strength <= 1) return 'Weak';
    if (_strength <= 3) return 'Medium';
    return 'Strong';
  }

  Future<void> _register() async {
    if (_usernameCtrl.text.trim().isEmpty || _passwordCtrl.text.isEmpty) {
      setState(() => _error = 'Please fill all fields');
      return;
    }
    setState(() { _loading = true; _error = null; _success = null; });
    try {
      final data = await ApiService.register(_usernameCtrl.text.trim(), _passwordCtrl.text);
      if (data['success'] == true) {
        setState(() => _success = 'Registration successful! Redirecting to login...');
        await Future.delayed(const Duration(seconds: 2));
        if (mounted) Navigator.pushReplacementNamed(context, '/login');
      } else {
        setState(() => _error = data['message'] ?? 'Registration failed');
      }
    } catch (e) {
      setState(() => _error = 'Network error. Check if server is running.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF6A11CB), Colors.white],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 20)],
                ),
                child: Column(
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.person_add, color: Color(0xFF4361EE), size: 28),
                        SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Admin Registration', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                            Text('Create your administrator account', style: TextStyle(color: Colors.grey, fontSize: 12)),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    TextField(
                      controller: _usernameCtrl,
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.person_outline),
                        labelText: 'Username',
                        hintText: 'Enter university name',
                      ),
                    ),
                    const SizedBox(height: 16),

                    TextField(
                      controller: _passwordCtrl,
                      obscureText: !_showPassword,
                      onChanged: _checkStrength,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.lock_outline),
                        labelText: 'Password',
                        hintText: 'Create strong password',
                        suffixIcon: IconButton(
                          icon: Icon(_showPassword ? Icons.visibility_off : Icons.visibility),
                          onPressed: () => setState(() => _showPassword = !_showPassword),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Strength bar
                    if (_passwordCtrl.text.isNotEmpty) ...[
                      LinearProgressIndicator(
                        value: _strength / 5,
                        color: _strengthColor,
                        backgroundColor: Colors.grey[200],
                      ),
                      const SizedBox(height: 4),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Text(_strengthText, style: TextStyle(color: _strengthColor, fontSize: 11)),
                      ),
                      const SizedBox(height: 8),

                      // Requirements
                      _req('At least 8 characters', _passwordCtrl.text.length >= 8),
                      _req('One uppercase letter', _passwordCtrl.text.contains(RegExp(r'[A-Z]'))),
                      _req('One lowercase letter', _passwordCtrl.text.contains(RegExp(r'[a-z]'))),
                      _req('One number', _passwordCtrl.text.contains(RegExp(r'[0-9]'))),
                      _req('One special character', _passwordCtrl.text.contains(RegExp(r'[^A-Za-z0-9]'))),
                    ],
                    const SizedBox(height: 16),

                    if (_error != null)
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(8)),
                        child: Text(_error!, style: const TextStyle(color: AppColors.red, fontSize: 12)),
                      ),
                    if (_success != null)
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(color: AppColors.greenBg, borderRadius: BorderRadius.circular(8)),
                        child: Text(_success!, style: const TextStyle(color: AppColors.green, fontSize: 12)),
                      ),
                    const SizedBox(height: 16),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _loading ? null : _register,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF4361EE),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: _loading
                            ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Text('Register Account', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('Already have an account? ', style: TextStyle(color: Colors.grey, fontSize: 13)),
                        GestureDetector(
                          onTap: () => Navigator.pushReplacementNamed(context, '/login'),
                          child: const Text('Login here', style: TextStyle(color: Color(0xFF4361EE), fontWeight: FontWeight.w700, fontSize: 13)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _req(String label, bool met) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Icon(met ? Icons.check_circle : Icons.circle_outlined, size: 14, color: met ? Colors.green : Colors.grey),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(fontSize: 11, color: met ? Colors.green : Colors.grey)),
        ],
      ),
    );
  }
}