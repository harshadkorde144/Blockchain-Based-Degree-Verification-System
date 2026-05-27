// lib/screens/home_screen.dart

import 'package:flutter/material.dart';
import '../config/app_theme.dart';
import '../services/api_service.dart';
import '../widgets/gov_header.dart';
import 'student_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Map<String, dynamic> _stats = {};
  List<dynamic> _announcements = [];
  bool _loadingStats = true;
  int _tickerIndex = 0;
  String _currentLang = 'en';

  final _schemes = [
    {'cat': 'btech', 'icon': Icons.memory, 'color': Colors.blue, 'title': 'AICTE – B.Tech Portal', 'desc': 'Technical Education approval for B.Tech programs', 'tag': 'B.Tech'},
    {'cat': 'btech', 'icon': Icons.laptop, 'color': Colors.green, 'title': 'NPTEL – Free Courses', 'desc': 'Free online courses from IITs and IISc', 'tag': 'B.Tech'},
    {'cat': 'diploma', 'icon': Icons.build, 'color': Colors.orange, 'title': 'NCVT – Diploma Portal', 'desc': 'Official diploma & ITI certificate verification', 'tag': 'Diploma'},
    {'cat': 'medical', 'icon': Icons.favorite, 'color': Colors.red, 'title': 'NMC – Medical Portal', 'desc': 'MBBS, MD degree verification portal', 'tag': 'Medical'},
    {'cat': 'arts', 'icon': Icons.book, 'color': Colors.purple, 'title': 'UGC – University Grants', 'desc': 'BA, BCom, BSc degree recognition', 'tag': 'Arts'},
    {'cat': 'skill', 'icon': Icons.handshake, 'color': Colors.teal, 'title': 'PMKVY – Skill Development', 'desc': 'Free skill training with government certificate', 'tag': 'Skill'},
    {'cat': 'scholarship', 'icon': Icons.star, 'color': Colors.orange, 'title': 'NSP – Scholarship Portal', 'desc': 'All government scholarships at one place', 'tag': 'Scholarship'},
    {'cat': 'scholarship', 'icon': Icons.stars, 'color': Colors.red, 'title': 'Mahadbt – Maharashtra', 'desc': 'Maharashtra government scholarships', 'tag': 'Scholarship'},
  ];

  String _selectedCat = 'all';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final stats = await ApiService.getPublicStats();
      final anns = await ApiService.getAnnouncements();
      if (mounted) {
        setState(() {
          _stats = stats;
          _announcements = anns.isNotEmpty
              ? anns
              : [
            {'message': '📢 All universities are requested to upload degree certificates before 31st May 2026.', 'priority': 'important'},
            {'message': '🔒 BlockVerify Portal is now secured with Ethereum Blockchain — All records are tamper-proof', 'priority': 'normal'},
            {'message': '⚡ New Feature: QR Code scanning for instant certificate verification is now live!', 'priority': 'normal'},
          ];
          _loadingStats = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loadingStats = false);
    }
  }

  List get _filteredSchemes =>
      _selectedCat == 'all' ? _schemes : _schemes.where((s) => s['cat'] == _selectedCat).toList();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const AppDrawer(currentRoute: '/'),
      body: CustomScrollView(
        slivers: [
          _buildSliverAppBar(),
          SliverToBoxAdapter(child: _buildHero()),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildTicker(),
                  const SizedBox(height: 20),
                  _buildStats(),
                  const SizedBox(height: 24),
                  _buildVerifyCard(),
                  const SizedBox(height: 24),
                  _buildHowItWorks(),
                  const SizedBox(height: 24),
                  const SectionTitle(title: 'Education Schemes & Programs', icon: Icons.school),
                  const SizedBox(height: 16),
                  _buildCategoryTabs(),
                  const SizedBox(height: 12),
                  _buildSchemesList(),
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSliverAppBar() {
    return SliverAppBar(
      pinned: true,
      backgroundColor: AppColors.primary2,
      expandedHeight: 0,
      leading: Builder(
        builder: (ctx) => IconButton(
          icon: const Icon(Icons.menu, color: Colors.white),
          onPressed: () => Scaffold.of(ctx).openDrawer(),
        ),
      ),
      title: const Row(
        children: [
          Icon(Icons.account_balance, color: Colors.white, size: 20),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'BlockVerify',
              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(4),
        child: Container(height: 4, color: AppColors.accent),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pushNamed(context, '/login'),
          child: const Text('Login', style: TextStyle(color: Colors.white, fontSize: 12)),
        ),
      ],
    );
  }

  Widget _buildHero() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF1A3A6B), Color(0xFF0F2550), Color(0xFF1A3A6B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
      child: Column(
        children: [
          const Text('🎓 Degree Certificate Verification Portal',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          const Text(
            'Blockchain technology se secured — Certificate upload karke turant verify karo. Instant, tamper-proof, government verified.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.5),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              _heroBadge(Icons.shield, 'Blockchain Secured'),
              _heroBadge(Icons.bolt, 'Instant Verification'),
              _heroBadge(Icons.account_balance, 'University Verified'),
              _heroBadge(Icons.public, 'Pan India Valid'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _heroBadge(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.12),
        border: Border.all(color: Colors.white.withOpacity(0.2)),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 14),
          const SizedBox(width: 5),
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _buildTicker() {
    if (_announcements.isEmpty) return const SizedBox.shrink();
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3CD),
        border: Border.all(color: const Color(0xFFFFC107)),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            height: double.infinity,
            color: Colors.red,
            child: const Row(
              children: [
                Icon(Icons.campaign, color: Colors.white, size: 14),
                SizedBox(width: 4),
                Text('LIVE', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                _announcements.isNotEmpty
                    ? (_announcements[_tickerIndex % _announcements.length]['message'] ?? '')
                    : '',
                style: const TextStyle(fontSize: 11.5, color: Color(0xFF4A5568)),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.navigate_next, size: 18),
            onPressed: () => setState(() => _tickerIndex++),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
          const SizedBox(width: 8),
        ],
      ),
    );
  }

  Widget _buildStats() {
    final data = _stats;
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.6,
      children: [
        StatCard(
          number: _loadingStats ? '...' : '${data['totalCertificates'] ?? 0}',
          label: 'Certificates Issued',
          topColor: AppColors.primary,
          isLoading: _loadingStats,
        ),
        StatCard(
          number: _loadingStats ? '...' : '${data['totalInstitutions'] ?? 0}',
          label: 'Registered Universities',
          topColor: AppColors.accent,
          isLoading: _loadingStats,
        ),
        StatCard(
          number: _loadingStats ? '...' : '${data['verificationAccuracy'] ?? 100}%',
          label: 'Verification Accuracy',
          topColor: AppColors.green,
          isLoading: _loadingStats,
        ),
        StatCard(
          number: _loadingStats ? '...' : '${data['fakeCertificates'] ?? 0}',
          label: 'Fake Certificates Detected',
          topColor: AppColors.red,
          isLoading: _loadingStats,
        ),
      ],
    );
  }

  Widget _buildVerifyCard() {
    return Card(
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: const BoxDecoration(
              color: AppColors.accent,
              borderRadius: BorderRadius.only(topLeft: Radius.circular(10), topRight: Radius.circular(10)),
            ),
            child: const Row(
              children: [
                Icon(Icons.search, color: Colors.white),
                SizedBox(width: 10),
                Text('Certificate Verification', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Apna original degree certificate upload karo. System automatically blockchain pe verify karega.',
                  style: TextStyle(color: AppColors.text3, fontSize: 13, height: 1.5),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.upload_file),
                    label: const Text('Verify Certificate'),
                    onPressed: () => Navigator.pushNamed(context, '/student'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHowItWorks() {
    final steps = [
      {'icon': Icons.upload, 'title': 'Step 1 — Upload', 'desc': 'Apna certificate PDF ya image upload karo'},
      {'icon': Icons.link, 'title': 'Step 2 — Blockchain Check', 'desc': 'System automatically blockchain pe verify karta hai'},
      {'icon': Icons.check_circle, 'title': 'Step 3 — Result', 'desc': 'Valid ya Invalid — student ka naam, course ke saath'},
    ];
    return Column(
      children: steps.map((step) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.bg2,
          borderRadius: BorderRadius.circular(10),
          border: Border(left: BorderSide(color: AppColors.accent, width: 3)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)],
        ),
        child: Row(
          children: [
            Icon(step['icon'] as IconData, color: AppColors.accent, size: 28),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(step['title'] as String, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  Text(step['desc'] as String, style: const TextStyle(color: AppColors.text3, fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
      )).toList(),
    );
  }

  Widget _buildCategoryTabs() {
    final cats = [
      {'id': 'all', 'label': 'All'},
      {'id': 'btech', 'label': 'B.Tech'},
      {'id': 'diploma', 'label': 'Diploma'},
      {'id': 'medical', 'label': 'Medical'},
      {'id': 'arts', 'label': 'Arts'},
      {'id': 'skill', 'label': 'Skill'},
      {'id': 'scholarship', 'label': 'Scholarship'},
    ];
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: cats.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final cat = cats[i];
          final isActive = _selectedCat == cat['id'];
          return GestureDetector(
            onTap: () => setState(() => _selectedCat = cat['id']!),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: isActive ? AppColors.primary : AppColors.bg2,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: isActive ? AppColors.primary : AppColors.border),
              ),
              child: Text(
                cat['label']!,
                style: TextStyle(
                  color: isActive ? Colors.white : AppColors.text2,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSchemesList() {
    return Column(
      children: _filteredSchemes.map((scheme) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.bg2,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)],
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: (scheme['color'] as Color).withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(scheme['icon'] as IconData, color: scheme['color'] as Color, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(scheme['title'] as String, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  Text(scheme['desc'] as String, style: const TextStyle(color: AppColors.text3, fontSize: 11, height: 1.4)),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.bg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      scheme['tag'] as String,
                      style: const TextStyle(color: AppColors.primary, fontSize: 10, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, size: 14, color: AppColors.text3),
          ],
        ),
      )).toList(),
    );
  }
}