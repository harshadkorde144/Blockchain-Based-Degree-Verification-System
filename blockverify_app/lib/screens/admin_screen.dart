// lib/screens/admin_screen.dart

import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:jwt_decoder/jwt_decoder.dart';
import '../config/app_theme.dart';
import '../services/api_service.dart';
import '../widgets/gov_header.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final _studentCtrl = TextEditingController();
  final _courseCtrl = TextEditingController();
  String? _fileName;
  Uint8List? _fileBytes;
  bool _submitting = false;
  String? _successMsg;
  String? _errorMsg;
  Map<String, dynamic> _stats = {};
  List<dynamic> _recentCerts = [];
  bool _loadingData = true;
  String _username = 'University';
  String? _token;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    _token = await ApiService.getToken();
    if (_token == null) {
      if (mounted) Navigator.pushReplacementNamed(context, '/login');
      return;
    }
    try {
      final payload = JwtDecoder.decode(_token!);
      _username = payload['username'] ?? 'University';
    } catch (_) {}
    await _loadAll();
  }

  Future<void> _loadAll() async {
    try {
      final stats = await ApiService.getCertificateStats(_token!);
      final certs = await ApiService.getCertificateList(_token!);
      if (mounted) {
        setState(() {
          _stats = stats;
          _recentCerts = certs;
          _loadingData = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loadingData = false);
    }
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
      withData: true,
    );
    if (result != null && result.files.single.bytes != null) {
      setState(() {
        _fileName = result.files.single.name;
        _fileBytes = result.files.single.bytes;
      });
    }
  }

  Future<void> _issueCertificate() async {
    if (_studentCtrl.text.trim().isEmpty) {
      setState(() => _errorMsg = 'Student name required');
      return;
    }
    if (_courseCtrl.text.trim().isEmpty) {
      setState(() => _errorMsg = 'Course name required');
      return;
    }
    if (_fileBytes == null) {
      setState(() => _errorMsg = 'Please upload certificate document');
      return;
    }

    setState(() { _submitting = true; _errorMsg = null; _successMsg = null; });

    try {
      final hash = ApiService.computeSha256(_fileBytes!);
      final data = await ApiService.issueCertificate(
        filename: _fileName!,
        studentName: _studentCtrl.text.trim(),
        courseName: _courseCtrl.text.trim(),
        hash: hash,
        token: _token!,
      );

      if (data['success'] == true) {
        setState(() {
          _successMsg = '✅ Certificate issued!\nTx: ${data['txHash']?.toString().substring(0, 20)}...';
          _studentCtrl.clear();
          _courseCtrl.clear();
          _fileName = null;
          _fileBytes = null;
        });
        await _loadAll();
      } else {
        setState(() => _errorMsg = data['error'] ?? data['message'] ?? 'Issue failed');
      }
    } catch (e) {
      setState(() => _errorMsg = 'Error: $e');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Logout karna chahte hain?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Logout')),
        ],
      ),
    );
    if (confirm == true) {
      await ApiService.clearToken();
      if (mounted) Navigator.pushReplacementNamed(context, '/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const AppDrawer(currentRoute: '/admin'),
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        leading: Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(Icons.menu, color: Colors.white),
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('BlockVerify Admin', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
            Text('🎓 $_username', style: const TextStyle(color: Colors.white70, fontSize: 11)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            onPressed: _logout,
            tooltip: 'Logout',
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(4),
          child: SizedBox(height: 4, child: ColoredBox(color: AppColors.accent)),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Stats row
            Row(
              children: [
                Expanded(child: StatCard(number: '${_stats['totalCertificates'] ?? 0}', label: 'Total Issued', isLoading: _loadingData)),
                const SizedBox(width: 10),
                Expanded(child: StatCard(number: '${_stats['pendingRequests'] ?? 0}', label: 'Pending', topColor: AppColors.accent, isLoading: _loadingData)),
                const SizedBox(width: 10),
                Expanded(child: StatCard(number: '${_stats['verifiedCertificates'] ?? 0}', label: 'Verified', topColor: AppColors.green, isLoading: _loadingData)),
              ],
            ),
            const SizedBox(height: 24),

            // Issue Card
            Card(
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.only(topLeft: Radius.circular(10), topRight: Radius.circular(10)),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.edit_document, color: Colors.white),
                        SizedBox(width: 10),
                        Text('Issue New Degree Certificate', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        TextField(
                          controller: _studentCtrl,
                          decoration: const InputDecoration(
                            prefixIcon: Icon(Icons.person),
                            labelText: 'Student Full Name',
                            hintText: 'e.g. Rahul Sharma',
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _courseCtrl,
                          decoration: const InputDecoration(
                            prefixIcon: Icon(Icons.book),
                            labelText: 'Course / Degree',
                            hintText: 'e.g. B.Tech Computer Science',
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Upload area
                        GestureDetector(
                          onTap: _pickFile,
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: _fileName != null ? AppColors.primary : AppColors.border,
                                width: 1.5,
                              ),
                            ),
                            child: Column(
                              children: [
                                Icon(
                                  _fileName != null ? Icons.check_circle : Icons.cloud_upload,
                                  size: 40,
                                  color: _fileName != null ? AppColors.green : AppColors.primary,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _fileName ?? 'Upload Certificate Document',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: _fileName != null ? AppColors.green : AppColors.text,
                                    fontSize: 13,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const Text('PDF, JPG, PNG — Max 10MB', style: TextStyle(color: AppColors.text3, fontSize: 11)),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Alert messages
                        if (_errorMsg != null) _alertBox(_errorMsg!, isError: true),
                        if (_successMsg != null) _alertBox(_successMsg!, isError: false),

                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            icon: _submitting
                                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                : const Icon(Icons.send),
                            label: Text(_submitting ? 'Processing on Blockchain...' : 'Issue Certificate on Blockchain'),
                            onPressed: _submitting ? null : _issueCertificate,
                            style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Recent Certificates
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const SectionTitle(title: 'Recently Issued', icon: Icons.history),
                IconButton(
                  icon: const Icon(Icons.refresh, color: AppColors.primary),
                  onPressed: _loadAll,
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildRecentList(),
          ],
        ),
      ),
    );
  }

  Widget _alertBox(String msg, {required bool isError}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isError ? AppColors.redBg : AppColors.greenBg,
        borderRadius: BorderRadius.circular(8),
        border: Border(left: BorderSide(color: isError ? AppColors.red : AppColors.green, width: 4)),
      ),
      child: Row(
        children: [
          Icon(isError ? Icons.error : Icons.check_circle, color: isError ? AppColors.red : AppColors.green, size: 18),
          const SizedBox(width: 8),
          Expanded(child: Text(msg, style: TextStyle(color: isError ? AppColors.red : AppColors.green, fontSize: 12))),
        ],
      ),
    );
  }

  Widget _buildRecentList() {
    if (_loadingData) return const Center(child: CircularProgressIndicator());
    if (_recentCerts.isEmpty) {
      return const Center(child: Text('No certificates issued yet.', style: TextStyle(color: AppColors.text3)));
    }
    return Column(
      children: _recentCerts.take(10).map((cert) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.bg2,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(cert['studentName'] ?? '-', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  Text(cert['courseName'] ?? '-', style: const TextStyle(color: AppColors.text2, fontSize: 12)),
                  Text(
                    (cert['hash'] ?? '').toString().substring(0, 18) + '...',
                    style: const TextStyle(color: AppColors.text3, fontSize: 10, fontFamily: 'monospace'),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: cert['verified'] == true ? AppColors.greenBg : const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    cert['verified'] == true ? '✅ Verified' : '⏳ Pending',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: cert['verified'] == true ? AppColors.green : const Color(0xFF92400E),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  cert['createdAt'] != null
                      ? DateTime.parse(cert['createdAt']).toLocal().toString().substring(0, 10)
                      : '-',
                  style: const TextStyle(color: AppColors.text3, fontSize: 10),
                ),
              ],
            ),
          ],
        ),
      )).toList(),
    );
  }
}