// lib/screens/student_screen.dart

import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../config/app_theme.dart';
import '../services/api_service.dart';
import '../widgets/gov_header.dart';

class StudentScreen extends StatefulWidget {
  const StudentScreen({super.key});

  @override
  State<StudentScreen> createState() => _StudentScreenState();
}

class _StudentScreenState extends State<StudentScreen> {
  String? _fileName;
  Uint8List? _fileBytes;
  bool _verifying = false;
  Map<String, dynamic>? _result;
  bool? _isValid;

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
        _result = null;
        _isValid = null;
      });
    }
  }

  Future<void> _verify() async {
    if (_fileBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('⚠️ Pehle certificate select karo!')),
      );
      return;
    }

    setState(() {
      _verifying = true;
      _result = null;
      _isValid = null;
    });

    try {
      final hash = ApiService.computeSha256(_fileBytes!);
      final data = await ApiService.verifyCertificate(hash);
      if (mounted) {
        setState(() {
          _isValid = data['valid'] == true;
          _result = data['certificate'];
          _verifying = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _verifying = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Certificate Verification'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Info text
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFBFDBFE)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline, color: Color(0xFF1D4ED8), size: 20),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Apna original degree certificate PDF ya image upload karo. System automatically blockchain pe verify karega.',
                      style: TextStyle(color: Color(0xFF1D4ED8), fontSize: 12, height: 1.5),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Upload area
            GestureDetector(
              onTap: _pickFile,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _fileName != null ? AppColors.primary : AppColors.border,
                    width: 2,
                    style: BorderStyle.values[1], // dashed effect via decoration
                  ),
                ),
                child: Column(
                  children: [
                    Icon(
                      _fileName != null ? Icons.check_circle : Icons.cloud_upload,
                      size: 52,
                      color: _fileName != null ? AppColors.green : AppColors.primary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _fileName != null ? '📄 $_fileName' : 'Certificate Upload Karo',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: _fileName != null ? AppColors.green : AppColors.text,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    const Text('PDF, JPG, PNG — Max 10MB', style: TextStyle(color: AppColors.text3, fontSize: 12)),
                    const SizedBox(height: 10),
                    OutlinedButton(
                      onPressed: _pickFile,
                      child: const Text('File Select Karo'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Verify button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: _verifying
                    ? const SizedBox(
                  width: 18, height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
                    : const Icon(Icons.verified_user),
                label: Text(_verifying ? 'Blockchain pe verify ho raha hai...' : 'Verify Certificate'),
                onPressed: _verifying ? null : _verify,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Result
            if (_isValid != null) _buildResult(),
          ],
        ),
      ),
    );
  }

  Widget _buildResult() {
    if (_isValid == true && _result != null) {
      final cert = _result!;
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.greenBg,
          borderRadius: BorderRadius.circular(10),
          border: Border(
            left: const BorderSide(color: AppColors.greenBorder, width: 5),
            top: Border.fromBorderSide(BorderSide(color: AppColors.greenBorder.withOpacity(0.4))).top,
            right: Border.fromBorderSide(BorderSide(color: AppColors.greenBorder.withOpacity(0.4))).right,
            bottom: Border.fromBorderSide(BorderSide(color: AppColors.greenBorder.withOpacity(0.4))).bottom,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.check_circle, color: AppColors.green, size: 22),
                SizedBox(width: 8),
                Text(
                  '✅ Certificate Valid — Blockchain Verified!',
                  style: TextStyle(color: AppColors.green, fontWeight: FontWeight.w800, fontSize: 14),
                ),
              ],
            ),
            const Divider(height: 20),
            _resultRow('Student Name', cert['studentName'] ?? '-'),
            _resultRow('Course / Degree', cert['courseName'] ?? '-'),
            _resultRow('Issue Date', cert['createdAt'] != null
                ? DateTime.parse(cert['createdAt']).toLocal().toString().substring(0, 10)
                : '-'),
            _resultRow('Issued By', cert['issuedByName'] ?? '-'),
            if (cert['txHash'] != null)
              _resultRow('Tx Hash', '${cert['txHash'].toString().substring(0, 20)}...'),
            const SizedBox(height: 12),
            if (cert['pdf'] != null)
              ElevatedButton.icon(
                icon: const Icon(Icons.picture_as_pdf),
                label: const Text('View Certificate PDF'),
                onPressed: () {
                  // URL launcher se open hoga
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('PDF: ${ApiService.pdfUrl(cert['pdf'])}')),
                  );
                },
              ),
          ],
        ),
      );
    } else {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.redBg,
          borderRadius: BorderRadius.circular(10),
          border: const Border(left: BorderSide(color: AppColors.red, width: 5)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.cancel, color: AppColors.red, size: 22),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '❌ Certificate is NOT Valid!',
                    style: TextStyle(color: AppColors.red, fontWeight: FontWeight.w800, fontSize: 14),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Text(
              'Yeh certificate blockchain pe registered nahi hai. Yeh FAKE certificate ho sakta hai ya kisi registered university ne issue nahi kiya. Agar aap samajhte hain ki yeh genuine hai, toh apni university se contact karo.',
              style: TextStyle(color: AppColors.red, fontSize: 12, height: 1.5),
            ),
          ],
        ),
      );
    }
  }

  Widget _resultRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label, style: const TextStyle(fontSize: 11, color: AppColors.text3, fontWeight: FontWeight.w600)),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(fontSize: 12, color: AppColors.text, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}

// Extension to avoid import cycle
extension on ApiService {
  static String pdfUrl(String path)=> '${const String.fromEnvironment('BASE_URL', defaultValue: 'http://10.0.2.2:5001')}$path';
}