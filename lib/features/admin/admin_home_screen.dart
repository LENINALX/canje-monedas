// lib/features/admin/admin_home_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/constants/app_colors.dart';
import '../../models/models.dart';
import '../../services/services.dart';
import '../../widgets/widgets.dart';
import 'admin_users_screen.dart';
import 'admin_institutions_screen.dart';
import 'admin_rewards_screen.dart';
import 'admin_stats_screen.dart';
import 'admin_redemptions_screen.dart';

class AdminHomeScreen extends StatefulWidget {
  final UserModel admin;
  const AdminHomeScreen({super.key, required this.admin});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  int _currentIndex = 0;
  int _refreshVersion = 0;
  final _backendService = BackendService();
  final _authService = AuthService();

  Future<void> _logout() async {
    await _authService.signOut();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundGray,
      body: IndexedStack(
        index: _currentIndex,
        children: [
          _buildDashboard(),
          AdminUsersScreen(key: ValueKey('users-$_refreshVersion')),
          AdminInstitutionsScreen(
              key: ValueKey('institutions-$_refreshVersion')),
          const AdminRewardsScreen(),
          const AdminStatsScreen(),
          const AdminRedemptionsScreen(),
          _buildSettingsShortcut(),
        ],
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildBottomNav() {
    final items = [
      {'icon': Icons.dashboard_rounded, 'label': 'Dashboard'},
      {'icon': Icons.people_alt_rounded, 'label': 'Usuarios'},
      {'icon': Icons.school_rounded, 'label': 'Instituciones'},
      {'icon': Icons.card_giftcard_rounded, 'label': 'Premios'},
      {'icon': Icons.bar_chart_rounded, 'label': 'Estadísticas'},
      {'icon': Icons.sync_alt_rounded, 'label': 'Canjes'},
      {'icon': Icons.settings_rounded, 'label': 'Monedas'},
    ];

    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(items.length, (i) {
              final selected = _currentIndex == i;
              return GestureDetector(
                onTap: () => setState(() {
                  _currentIndex = i;
                  if (i == 1 || i == 2) _refreshVersion++;
                }),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: EdgeInsets.symmetric(
                    horizontal: selected ? 12 : 8,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? AppColors.accentPurple.withValues(alpha: 0.12)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        items[i]['icon'] as IconData,
                        size: selected ? 20 : 18,
                        color: selected
                            ? AppColors.accentPurple
                            : AppColors.lightText,
                      ),
                      if (selected) ...[
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            items[i]['label'] as String,
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                            style: GoogleFonts.nunito(
                              color: AppColors.accentPurple,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget _buildSettingsShortcut() => Scaffold(
        backgroundColor: AppColors.backgroundGray,
        appBar: AppBar(
          title: Text('Monedas',
              style: GoogleFonts.nunito(fontWeight: FontWeight.w700)),
          automaticallyImplyLeading: false,
        ),
        body: Center(
          child: FilledButton.icon(
            onPressed: () => Navigator.pushNamed(context, '/admin/settings'),
            icon: const Icon(Icons.scale_rounded),
            label: const Text('Ver conversión por peso'),
          ),
        ),
      );

  Widget _buildLogoutButton() {
    return GestureDetector(
      onTap: _logout,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: AppColors.error.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Center(
          child: Icon(
            Icons.logout_rounded,
            color: AppColors.error,
          ),
        ),
      ),
    );
  }

  Widget _buildDashboard() {
    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Panel Admin 🌱',
                            style: GoogleFonts.nunito(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              color: AppColors.darkText,
                            ),
                          ),
                          Text(
                            'Bienvenido, ${widget.admin.name.split(' ').first}',
                            style: GoogleFonts.nunito(
                              color: AppColors.mediumText,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              gradient: AppColors.purpleGradient,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'Admin',
                              style: GoogleFonts.nunito(
                                color: AppColors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          _buildLogoutButton(),
                        ],
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // Stats Cards
                  StreamBuilder<Map<String, dynamic>>(
                    stream: _backendService.getGlobalStats(),
                    builder: (context, snapshot) {
                      final stats = snapshot.data ?? {};
                      final totalKilos = stats['totalBottles'] ?? 0;
                      final totalCoins = stats['totalCoins'] ?? 0;
                      final totalRedemptions = stats['totalRedemptions'] ?? 0;
                      final totalDeliveries = stats['totalDeliveries'] ?? 0;

                      return Column(
                        children: [
                          // Big stat card
                          GradientCard(
                            gradient: AppColors.primaryGradient,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Kilogramos reciclados',
                                      style: GoogleFonts.nunito(
                                        color: AppColors.white.withValues(
                                          alpha: 0.8,
                                        ),
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '$totalKilos kg',
                                      style: GoogleFonts.nunito(
                                        color: AppColors.white,
                                        fontSize: 44,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    Text(
                                      'registrados en todos los cursos',
                                      style: GoogleFonts.nunito(
                                        color: AppColors.white.withValues(
                                          alpha: 0.7,
                                        ),
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                                const Text(
                                  '♻️',
                                  style: TextStyle(fontSize: 52),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 12),

                          // Small stats grid
                          GridView.count(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            childAspectRatio: 1.0,
                            children: [
                              StatCard(
                                label: 'EcoCoins entregadas',
                                value: '$totalCoins',
                                emoji: '🪙',
                                color: AppColors.warning,
                              ),
                              StatCard(
                                label: 'Premios canjeados',
                                value: '$totalRedemptions',
                                emoji: '🎁',
                                color: AppColors.accentPurple,
                              ),
                              StatCard(
                                label: 'Entregas registradas',
                                value: '$totalDeliveries',
                                emoji: '📦',
                                color: AppColors.info,
                              ),
                              StatCard(
                                label: 'CO₂ evitado (est.)',
                                value:
                                    '${(totalKilos * 0.082).toStringAsFixed(1)}kg',
                                emoji: '🌍',
                                color: AppColors.darkGreen,
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),

                  const SizedBox(height: 24),

                  // Quick actions for admin
                  Text(
                    'Acciones rápidas',
                    style: GoogleFonts.nunito(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.darkText,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildAdminQuickActions(),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAdminQuickActions() {
    final actions = [
      {'label': 'Usuarios', 'emoji': '👥', 'idx': 1},
      {'label': 'Instituciones', 'emoji': '🏫', 'idx': 2},
      {'label': 'Premios', 'emoji': '🎁', 'idx': 3},
      {'label': 'Estadísticas', 'emoji': '📈', 'idx': 4},
      {'label': 'Canjes', 'emoji': '🔄', 'idx': 5},
      {'label': 'Configuración', 'emoji': '⚙️', 'idx': 5},
    ];

    return GridView.count(
      crossAxisCount: 3,
      crossAxisSpacing: 2,
      mainAxisSpacing: 0.5,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: actions.map((a) {
        return QuickActionCard(
          label: a['label'] as String,
          emoji: a['emoji'] as String,
          color: AppColors.primaryGreen,
          onTap: () {
            if (a['idx'] == 6) {
              Navigator.pushNamed(context, '/admin/institutions');
              return;
            }
            setState(() => _currentIndex = a['idx'] as int);
          },
        );
      }).toList(),
    );
  }
}
