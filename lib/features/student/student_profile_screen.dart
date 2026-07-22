// lib/features/student/student_profile_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/constants/app_colors.dart';
import '../../models/models.dart';
import '../../services/achievement_service.dart';
import '../../services/services.dart';

class StudentProfileScreen extends StatefulWidget {
  final UserModel user;
  const StudentProfileScreen({super.key, required this.user});

  @override
  State<StudentProfileScreen> createState() => _StudentProfileScreenState();
}

class _StudentProfileScreenState extends State<StudentProfileScreen> {
  late UserModel _currentUser;
  final AuthService _authService = AuthService();
  final BackendService _backendService = BackendService();

  @override
  void initState() {
    super.initState();
    _currentUser = widget.user;
    _refreshCurrentUser();
  }

  Future<void> _refreshCurrentUser() async {
    try {
      final refreshed = await _authService.getCurrentUser();
      if (!mounted || refreshed == null) return;
      final hydratedUser = await _backendService.hydrateCourseStats(refreshed);
      if (!mounted) return;
      setState(() => _currentUser = hydratedUser);
    } catch (_) {
      // Keep the last known user if refresh fails.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundGray,
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Column(
              children: [
                _buildProfileHeader(context, _currentUser),
                const SizedBox(height: 20),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildStatsRow(_currentUser),
                      const SizedBox(height: 20),
                      _buildAchievements(_currentUser),
                      const SizedBox(height: 20),
                      _buildMenuSection(context, _authService),
                      const SizedBox(height: 30),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileHeader(BuildContext context, UserModel user) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 60, 20, 32),
      decoration: const BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(36)),
      ),
      child: Column(
        children: [
          // Avatar
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              color: AppColors.white,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.white, width: 3),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Center(
              child: Text(
                user.initials,
                style: GoogleFonts.nunito(
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryGreen,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            user.name,
            style: GoogleFonts.nunito(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.white,
            ),
          ),
          const SizedBox(height: 4),
          if (user.studentCode != null)
            Text(
              'Código: ${user.studentCode}',
              style: GoogleFonts.nunito(
                color: AppColors.white.withValues(alpha: 0.8),
                fontSize: 13,
              ),
            ),
          const SizedBox(height: 4),
          if (user.grade != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                user.grade!,
                style: GoogleFonts.nunito(
                  color: AppColors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStatsRow(UserModel user) {
    return Row(
      children: [
        Expanded(
          child: _statBox(
            '🪙',
            '${user.totalCoins}',
            'EcoCoins',
            AppColors.primaryGreen,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _statBox(
            '♻️',
            '${user.totalBottles}',
            'Botellas',
            AppColors.accentPurple,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(child: _statBox('🏆', '#1', 'Posición', AppColors.gold)),
      ],
    );
  }

  Widget _statBox(String emoji, String value, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.12),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 24)),
          const SizedBox(height: 6),
          Text(
            value,
            style: GoogleFonts.nunito(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          Text(
            label,
            style: GoogleFonts.nunito(fontSize: 11, color: AppColors.lightText),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildAchievements(UserModel user) {
    final achievements = AchievementService.getAchievementsStatus(user);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Logros 🏆',
          style: GoogleFonts.nunito(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.darkText,
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 100,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: achievements.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (ctx, i) {
              final a = achievements[i];
              final achievement = a['achievement'] as Achievement;
              final earned = a['earned'] as bool;
              return Container(
                width: 84,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: earned ? AppColors.white : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(16),
                  border: earned
                      ? Border.all(
                          color: AppColors.gold.withValues(alpha: 0.4),
                          width: 2,
                        )
                      : null,
                  boxShadow: earned
                      ? [
                          BoxShadow(
                            color: AppColors.gold.withValues(alpha: 0.2),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ]
                      : null,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      achievement.emoji,
                      style: TextStyle(
                        fontSize: 28,
                        color: earned ? null : null,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      achievement.title,
                      style: GoogleFonts.nunito(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color:
                            earned ? AppColors.darkText : AppColors.lightText,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildMenuSection(BuildContext context, AuthService authService) {
    final items = [
      {
        'icon': '📋',
        'label': 'Mi Historial',
        'color': AppColors.info,
        'onTap': () => Navigator.pushNamed(
              context,
              '/student/history',
              arguments: _currentUser,
            ),
      },
      {
        'icon': '🎁',
        'label': 'Tienda de premios',
        'color': AppColors.accentPurple,
        'onTap': () => Navigator.pushNamed(
              context,
              '/student/rewards',
              arguments: _currentUser,
            ),
      },
      {
        'icon': '🏆',
        'label': 'Ranking',
        'color': AppColors.gold,
        'onTap': () => Navigator.pushNamed(context, '/student/ranking'),
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Configuración',
          style: GoogleFonts.nunito(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.darkText,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              ...items.asMap().entries.map((entry) {
                final i = entry.key;
                final item = entry.value;
                return Column(
                  children: [
                    ListTile(
                      onTap: item['onTap'] as VoidCallback,
                      leading: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: (item['color'] as Color).withValues(
                            alpha: 0.1,
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Center(
                          child: Text(
                            item['icon'] as String,
                            style: const TextStyle(fontSize: 18),
                          ),
                        ),
                      ),
                      title: Text(
                        item['label'] as String,
                        style: GoogleFonts.nunito(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                          color: AppColors.darkText,
                        ),
                      ),
                      trailing: const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.lightText,
                      ),
                    ),
                    if (i < items.length - 1)
                      Divider(
                        height: 1,
                        indent: 56,
                        color: Colors.grey.shade100,
                      ),
                  ],
                );
              }),
              Divider(height: 1, color: Colors.grey.shade100),
              ListTile(
                onTap: () async {
                  await authService.signOut();
                  if (!context.mounted) return;
                  Navigator.pushNamedAndRemoveUntil(
                    context,
                    '/login',
                    (_) => false,
                  );
                },
                leading: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Center(
                    child: Text('🚪', style: TextStyle(fontSize: 18)),
                  ),
                ),
                title: Text(
                  'Cerrar sesión',
                  style: GoogleFonts.nunito(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                    color: AppColors.error,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
