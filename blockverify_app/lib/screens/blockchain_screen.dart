// lib/screens/blockchain_screen.dart

import 'package:flutter/material.dart';
import '../config/app_theme.dart';
import '../config/api_config.dart';
import '../services/api_service.dart';
import '../widgets/gov_header.dart';

class BlockchainScreen extends StatefulWidget {
  const BlockchainScreen({super.key});
  @override
  State<BlockchainScreen> createState() => _BlockchainScreenState();
}

class _BlockchainScreenState extends State<BlockchainScreen> {
  List<dynamic> _certs = [];
  bool _loading = true;
  String? _error;
  final _hashCtrl = TextEditingController();
  String? _verifyResult;
  bool? _verifyValid;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final token = await ApiService.getToken() ?? '';
      final certs = await ApiService.getCertificateList(token);
      if (mounted) setState(() { _certs = certs; _loading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = 'Data load nahi hua: $e'; _loading = false; });
    }
  }

  Future<void> _verify() async {
    final hash = _hashCtrl.text.trim();
    if (hash.isEmpty) return;
    setState(() { _verifyResult = null; _verifyValid = null; });
    try {
      final data = await ApiService.verifyCertificate(hash);
      setState(() {
        _verifyValid = data['valid'] == true;
        if (_verifyValid == true) {
          final cert = data['certificate'];
          _verifyResult = 'Found!\nStudent: ${cert['studentName']}\nCourse: ${cert['courseName']}';
        } else {
          _verifyResult = 'Certificate not found on blockchain';
        }
      });
    } catch (e) {
      setState(() { _verifyResult = 'Error: $e'; _verifyValid = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Blockchain Records'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [IconButton(icon: const Icon(Icons.refresh, color: Colors.white), onPressed: _load)],
        bottom: const PreferredSize(preferredSize: Size.fromHeight(4), child: SizedBox(height: 4, child: ColoredBox(color: AppColors.accent))),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Smart Contract Details', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
              const Divider(height: 20),
              _infoRow('Network', 'Localhost / Sepolia'),
              _infoRow('Backend', ApiConfig.baseUrl),
              _infoRow('Contract', '0x5FbDB2315678...'),
            ])),
            const SizedBox(height: 14),
            _card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Verify On-Chain', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: TextField(controller: _hashCtrl, decoration: const InputDecoration(hintText: 'Enter hash', isDense: true))),
                const SizedBox(width: 10),
                ElevatedButton(onPressed: _verify, child: const Text('Verify')),
              ]),
              if (_verifyResult != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _verifyValid == true ? AppColors.greenBg : AppColors.redBg,
                    borderRadius: BorderRadius.circular(8),
                    border: Border(left: BorderSide(color: _verifyValid == true ? AppColors.green : AppColors.red, width: 4)),
                  ),
                  child: Text(_verifyResult!, style: TextStyle(color: _verifyValid == true ? AppColors.green : AppColors.red, fontSize: 13)),
                ),
              ],
            ])),
            const SizedBox(height: 14),
            const Text('Latest Certificates', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: AppColors.primary)),
            const SizedBox(height: 10),
            if (_loading) const Center(child: Padding(padding: EdgeInsets.all(30), child: CircularProgressIndicator()))
            else if (_error != null) Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: AppColors.redBg, borderRadius: BorderRadius.circular(8)),
              child: Text(_error!, style: const TextStyle(color: AppColors.red)),
            )
            else if (_certs.isEmpty) const Center(child: Padding(padding: EdgeInsets.all(20), child: Text('No certificates yet.', style: TextStyle(color: AppColors.text3))))
              else ..._certs.take(20).map((cert) => Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.border)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(cert['studentName'] ?? '-', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    Text(cert['filename'] ?? '-', style: const TextStyle(fontSize: 12, color: AppColors.text2)),
                    Text('Hash: ${(cert['hash'] ?? '').toString().length > 20 ? cert['hash'].toString().substring(0,20)+'...' : cert['hash'] ?? '-'}',
                        style: const TextStyle(fontSize: 10, fontFamily: 'monospace', color: AppColors.text3)),
                  ]),
                )).toList(),
          ],
        ),
      ),
    );
  }

  Widget _card({required Widget child}) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.border),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)]),
    child: child,
  );

  Widget _infoRow(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(width: 80, child: Text(label, style: const TextStyle(color: AppColors.text3, fontSize: 12))),
      Expanded(child: Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
    ]),
  );
}

// ==================== INSTITUTIONS ====================

class InstitutionsScreen extends StatefulWidget {
  const InstitutionsScreen({super.key});
  @override
  State<InstitutionsScreen> createState() => _InstitutionsScreenState();
}

class _InstitutionsScreenState extends State<InstitutionsScreen> {
  List<dynamic> _users = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final token = await ApiService.getToken() ?? '';
      final users = await ApiService.getUserList(token);
      if (mounted) setState(() { _users = users; _loading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = 'Load failed: $e'; _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Registered Institutions'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [IconButton(icon: const Icon(Icons.refresh, color: Colors.white), onPressed: _load)],
        bottom: const PreferredSize(preferredSize: Size.fromHeight(4), child: SizedBox(height: 4, child: ColoredBox(color: AppColors.accent))),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Icon(Icons.error_outline, color: AppColors.red, size: 48),
        const SizedBox(height: 12),
        Text(_error!, style: const TextStyle(color: AppColors.red), textAlign: TextAlign.center),
        const SizedBox(height: 12),
        ElevatedButton(onPressed: _load, child: const Text('Retry')),
      ]))
          : _users.isEmpty
          ? const Center(child: Text('No institutions registered.', style: TextStyle(color: AppColors.text3)))
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _users.length,
        itemBuilder: (_, i) {
          final user = _users[i];
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.border)),
            child: Row(children: [
              Container(width: 46, height: 46,
                  decoration: const BoxDecoration(color: Color(0xFFDBEAFE), shape: BoxShape.circle),
                  child: const Icon(Icons.account_balance, color: Color(0xFF1D4ED8), size: 24)),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(user['username'] ?? '-', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                const Text('Registered Institution', style: TextStyle(color: AppColors.text3, fontSize: 11)),
              ])),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: const Color(0xFFDBEAFE), borderRadius: BorderRadius.circular(12)),
                child: Text(user['role'] ?? 'issuer', style: const TextStyle(color: Color(0xFF1D4ED8), fontSize: 11, fontWeight: FontWeight.w700)),
              ),
            ]),
          );
        },
      ),
    );
  }
}

// ==================== DASHBOARD ====================

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Map<String, dynamic> _stats = {};
  List<dynamic> _users = [];
  bool _loading = true;
  String? _error;
  final _hashCtrl = TextEditingController();
  Map<String, dynamic>? _verifyResult;
  bool _verifying = false;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final token = await ApiService.getToken() ?? '';
      final stats = await ApiService.getCertificateStats(token);
      final users = await ApiService.getUserList(token);
      if (mounted) setState(() { _stats = stats; _users = users; _loading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = 'Load failed: $e'; _loading = false; });
    }
  }

  Future<void> _verifyHash() async {
    final hash = _hashCtrl.text.trim();
    if (hash.isEmpty) return;
    setState(() { _verifying = true; _verifyResult = null; });
    try {
      final data = await ApiService.verifyCertificate(hash);
      setState(() { _verifyResult = data; _verifying = false; });
    } catch (e) {
      setState(() { _verifying = false; });
    }
    _hashCtrl.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [IconButton(icon: const Icon(Icons.refresh, color: Colors.white), onPressed: _load)],
        bottom: const PreferredSize(preferredSize: Size.fromHeight(4), child: SizedBox(height: 4, child: ColoredBox(color: AppColors.accent))),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Icon(Icons.error_outline, color: AppColors.red, size: 48),
        const SizedBox(height: 12),
        Text(_error!, style: const TextStyle(color: AppColors.red), textAlign: TextAlign.center),
        const SizedBox(height: 12),
        ElevatedButton(onPressed: _load, child: const Text('Retry')),
      ]))
          : SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          GridView.count(
            crossAxisCount: 2, shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: 1.5,
            children: [
              StatCard(number: '${_stats['totalCertificates'] ?? 0}', label: 'Total Certificates', topColor: AppColors.primary),
              StatCard(number: '${_stats['verifiedCertificates'] ?? 0}', label: 'Verified', topColor: AppColors.green),
              StatCard(number: '${_users.length}', label: 'Institutions', topColor: AppColors.accent),
              StatCard(number: '${_stats['pendingRequests'] ?? 0}', label: 'Pending', topColor: AppColors.red),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.border)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Verify Certificate', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: TextField(controller: _hashCtrl, decoration: const InputDecoration(hintText: 'Enter certificate hash', isDense: true))),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: _verifying ? null : _verifyHash,
                  child: _verifying ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Verify'),
                ),
              ]),
              if (_verifyResult != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _verifyResult!['valid'] == true ? AppColors.greenBg : AppColors.redBg,
                    borderRadius: BorderRadius.circular(8),
                    border: Border(left: BorderSide(color: _verifyResult!['valid'] == true ? AppColors.green : AppColors.red, width: 4)),
                  ),
                  child: _verifyResult!['valid'] == true
                      ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Certificate Verified!', style: TextStyle(color: AppColors.green, fontWeight: FontWeight.w700)),
                    Text('Student: ${_verifyResult!['certificate']?['studentName'] ?? '-'}', style: const TextStyle(fontSize: 12)),
                    Text('Course: ${_verifyResult!['certificate']?['courseName'] ?? '-'}', style: const TextStyle(fontSize: 12)),
                  ])
                      : const Text('Certificate Not Found!', style: TextStyle(color: AppColors.red, fontWeight: FontWeight.w700)),
                ),
              ],
            ]),
          ),
        ]),
      ),
    );
  }
}