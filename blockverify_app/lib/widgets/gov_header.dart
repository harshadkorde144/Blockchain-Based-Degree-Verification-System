// lib/widgets/gov_header.dart

import 'package:flutter/material.dart';
import '../config/app_theme.dart';

class GovHeader extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final List<Widget>? actions;
  final bool showBackButton;

  const GovHeader({
    super.key,
    required this.title,
    this.actions,
    this.showBackButton = true,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 28);

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Gov top bar
        Container(
          color: AppColors.primary2,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
          child: const Row(
            children: [
              Text('🇮🇳', style: TextStyle(fontSize: 12)),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Government of India — Ministry of Education',
                  style: TextStyle(color: Colors.white70, fontSize: 10),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        // Main AppBar
        AppBar(
          backgroundColor: AppColors.primary,
          automaticallyImplyLeading: showBackButton,
          leading: showBackButton
              ? IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          )
              : null,
          title: Text(title,
              style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(4),
            child: Container(height: 4, color: AppColors.accent),
          ),
          actions: actions,
        ),
      ],
    );
  }
}

// ── Stat Card Widget
class StatCard extends StatelessWidget {
  final String number;
  final String label;
  final Color? topColor;
  final bool isLoading;

  const StatCard({
    super.key,
    required this.number,
    required this.label,
    this.topColor,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.bg2,
        borderRadius: BorderRadius.circular(10),
        border: Border(
          top: BorderSide(color: topColor ?? AppColors.primary, width: 3),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          isLoading
              ? const SizedBox(
            height: 24,
            width: 24,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
              : Text(
            number,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: topColor ?? AppColors.primary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11, color: AppColors.text3),
          ),
        ],
      ),
    );
  }
}

// ── Section Title
class SectionTitle extends StatelessWidget {
  final String title;
  final IconData icon;

  const SectionTitle({super.key, required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(bottom: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.accent, width: 2)),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary, size: 20),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Nav Drawer
class AppDrawer extends StatelessWidget {
  final String? currentRoute;

  const AppDrawer({super.key, this.currentRoute});

  @override
  Widget build(BuildContext context) {
    final items = [
      {'icon': Icons.home, 'label': 'Home', 'route': '/'},
      {'icon': Icons.verified_user, 'label': 'Verify Certificate', 'route': '/student'},
      {'icon': Icons.school, 'label': 'Issued Degrees', 'route': '/degrees'},
      {'icon': Icons.link, 'label': 'Blockchain Records', 'route': '/blockchain'},
      {'icon': Icons.business, 'label': 'Institutions', 'route': '/institutions'},
      {'icon': Icons.admin_panel_settings, 'label': 'Admin Panel', 'route': '/admin'},
      {'icon': Icons.dashboard, 'label': 'Dashboard', 'route': '/dashboard'},
    ];

    return Drawer(
      child: Column(
        children: [
          DrawerHeader(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.primary, AppColors.primary2],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.account_balance, color: Colors.white, size: 28),
                ),
                const SizedBox(height: 10),
                const Text(
                  'BlockVerify',
                  style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
                ),
                const Text(
                  'National Certificate Portal',
                  style: TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: items.map((item) {
                final isActive = currentRoute == item['route'];
                return ListTile(
                  leading: Icon(
                    item['icon'] as IconData,
                    color: isActive ? AppColors.accent : AppColors.text2,
                  ),
                  title: Text(
                    item['label'] as String,
                    style: TextStyle(
                      color: isActive ? AppColors.primary : AppColors.text,
                      fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                  selected: isActive,
                  selectedTileColor: AppColors.bg,
                  onTap: () {
                    Navigator.pop(context); // drawer band karo
                    final route = item['route'] as String;
                    if (route == '/') {
                      // Home pe jao — stack clear karke
                      Navigator.pushNamedAndRemoveUntil(context, '/', (r) => false);
                    } else {
                      // Dusre pages pe push karo
                      Navigator.pushNamed(context, route);
                    }
                  },
                );
              }).toList(),
            ),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.login, color: AppColors.primary),
            title: const Text('University Login', style: TextStyle(fontWeight: FontWeight.w600)),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, '/login');
            },
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}