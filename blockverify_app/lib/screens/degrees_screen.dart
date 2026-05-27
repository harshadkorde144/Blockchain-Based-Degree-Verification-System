// lib/screens/degrees_screen.dart

import 'package:flutter/material.dart';
import 'package:jwt_decoder/jwt_decoder.dart';
import '../config/app_theme.dart';
import '../services/api_service.dart';
import '../widgets/gov_header.dart';

class DegreesScreen extends StatefulWidget {
  const DegreesScreen({super.key});

  @override
  State<DegreesScreen> createState() => _DegreesScreenState();
}

class _DegreesScreenState extends State<DegreesScreen> {
  List<dynamic> _certs = [];
  bool _loading = true;
  String _uniName = 'University';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final token = await ApiService.getToken();
    if (token == null) { Navigator.pushReplacementNamed(context, '/login'); return; }
    try {
      final payload = JwtDecoder.decode(token);
      _uniName = payload['username'] ?? 'University';
    } catch (_) {}
    try {
      final certs = await ApiService.getCertificateList(token);
      if (mounted) setState(() { _certs = certs; _loading = false; });
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: GovHeader(
        title: '📜 $_uniName — Issued Degrees',
        actions: [IconButton(icon: const Icon(Icons.refresh, color: Colors.white), onPressed: () { setState(() => _loading = true); _load(); })],
      ) as PreferredSizeWidget,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _certs.isEmpty
          ? const Center(child: Text('No certificates issued yet.', style: TextStyle(color: AppColors.text3)))
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _certs.length,
        itemBuilder: (_, i) {
          final cert = _certs[i];
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(cert['studentName'] ?? '-',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: cert['verified'] == true ? AppColors.greenBg : const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        cert['verified'] == true ? '✅ Verified' : '⏳ Pending',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: cert['verified'] == true ? AppColors.green : AppColors.red,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(cert['courseName'] ?? '-', style: const TextStyle(color: AppColors.text2, fontSize: 13)),
                const SizedBox(height: 6),
                Text(
                  'Hash: ${(cert['hash'] ?? '').toString().substring(0, 24)}...',
                  style: const TextStyle(color: AppColors.text3, fontSize: 10, fontFamily: 'monospace'),
                ),
                if (cert['txHash'] != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Tx: ${cert['txHash'].toString().substring(0, 24)}...',
                    style: const TextStyle(color: AppColors.text3, fontSize: 10, fontFamily: 'monospace'),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}