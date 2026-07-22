// lib/features/student/student_home_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/constants/app_colors.dart';
import '../../models/models.dart';
import '../../services/services.dart';
import '../../widgets/widgets.dart';
import 'package:intl/intl.dart';
import '../history/student_history_screen.dart';
import '../rewards/rewards_screen.dart';
import '../ranking/ranking_screen.dart';
import 'student_profile_screen.dart';

class StudentHomeScreen extends StatefulWidget {
  final UserModel user;
  const StudentHomeScreen({super.key, required this.user});

  @override
  State<StudentHomeScreen> createState() => _StudentHomeScreenState();
}

class _StudentHomeScreenState extends State<StudentHomeScreen>
    with TickerProviderStateMixin {
  int _currentIndex = 0;
  final _authService = AuthService();
  final _backendService = BackendService();
  late UserModel _currentUser;

  late AnimationController _coinAnimController;
  late Animation<double> _coinScaleAnim;

  Future<void> _logout() async {
    await _authService.signOut();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
  }

  @override
  void initState() {
    super.initState();
    _currentUser = widget.user;
    _coinAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _coinScaleAnim = Tween<double>(begin: 0.7, end: 1.0).animate(
      CurvedAnimation(parent: _coinAnimController, curve: Curves.elasticOut),
    );
    _coinAnimController.forward();
    _refreshCurrentUser();
  }

  Future<void> _refreshCurrentUser() async {
    try {
      final user = await _authService.getCurrentUser();
      if (!mounted || user == null) return;
      final hydratedUser = await _backendService.hydrateCourseStats(user);
      if (!mounted) return;
      setState(() => _currentUser = hydratedUser);
    } catch (_) {
      // Keep rendering with the user provided from login if refresh fails.
    }
  }

  @override
  void dispose() {
    _coinAnimController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundGray,
      body: IndexedStack(
        index: _currentIndex,
        children: [
          _buildHomePage(),
          StudentHistoryScreen(user: _currentUser),
          RankingScreen(user: _currentUser),
          RewardsScreen(user: _currentUser),
          StudentProfileScreen(user: _currentUser),
        ],
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildBottomNav() {
    final items = [
      {'icon': '🏠', 'label': 'Inicio'},
      {'icon': '📋', 'label': 'Historial'},
      {'icon': '🏆', 'label': 'Ranking'},
      {'icon': '🎁', 'label': 'Premios'},
      {'icon': '👤', 'label': 'Perfil'},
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
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(items.length, (i) {
              final selected = _currentIndex == i;
              return GestureDetector(
                onTap: () => setState(() => _currentIndex = i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOut,
                  padding: EdgeInsets.symmetric(
                    horizontal: selected ? 18 : 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? AppColors.primaryGreen.withValues(alpha: 0.12)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        items[i]['icon']!,
                        style: TextStyle(fontSize: selected ? 20 : 18),
                      ),
                      if (selected) ...[
                        const SizedBox(width: 6),
                        Text(
                          items[i]['label']!,
                          style: GoogleFonts.nunito(
                            color: AppColors.primaryGreen,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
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

  Widget _buildHomePage() {
    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  _buildGreeting(),
                  const SizedBox(height: 20),

                  // Coins Card
                  _buildCoinCard(),
                  const SizedBox(height: 20),

                  // Quick Actions
                  Text(
                    'Acciones rápidas',
                    style: GoogleFonts.nunito(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.darkText,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildQuickActions(),
                  const SizedBox(height: 24),

                  // Recent Activity
                  Text(
                    'Actividad reciente',
                    style: GoogleFonts.nunito(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.darkText,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildRecentActivity(),
                  const SizedBox(height: 20),

                  // Eco tip
                  _buildEcoTip(),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGreeting() {
    final hour = DateTime.now().hour;
    String greeting;
    if (hour < 12) {
      greeting = '¡Buenos días';
    } else if (hour < 18) {
      greeting = '¡Buenas tardes';
    } else {
      greeting = '¡Buenas noches';
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$greeting,',
              style: GoogleFonts.nunito(
                fontSize: 15,
                color: AppColors.mediumText,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              '${_currentUser.name.split(' ').first}! 👋',
              style: GoogleFonts.nunito(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: AppColors.darkText,
              ),
            ),
          ],
        ),
        Row(
          children: [
            GestureDetector(
              onTap: _logout,
              child: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Center(
                  child: Icon(
                    Icons.logout_rounded,
                    color: AppColors.error,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            GestureDetector(
              onTap: () => setState(() => _currentIndex = 4),
              child: Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryGreen.withValues(alpha: 0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    _currentUser.initials,
                    style: GoogleFonts.nunito(
                      color: AppColors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCoinCard() {
    return ScaleTransition(
      scale: _coinScaleAnim,
      child: GradientCard(
        gradient: AppColors.cardGradient,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Mis EcoCoins',
                      style: GoogleFonts.nunito(
                        color: AppColors.white.withValues(alpha: 0.85),
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const Text('🪙', style: TextStyle(fontSize: 30)),
                        const SizedBox(width: 10),
                        Text(
                          '${_currentUser.totalCoins}',
                          style: GoogleFonts.nunito(
                            color: AppColors.white,
                            fontSize: 42,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Text('♻️', style: TextStyle(fontSize: 36)),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(height: 1, color: AppColors.white.withValues(alpha: 0.2)),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildCoinStat(
                    'Botellas', '${_currentUser.totalBottles}', '🍼'),
                _buildCoinStat('Posición', '#1', '🏆'),
                _buildCoinStat('Premios', '3', '🎁'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCoinStat(String label, String value, String emoji) {
    return Column(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 18)),
        const SizedBox(height: 4),
        Text(
          value,
          style: GoogleFonts.nunito(
            color: AppColors.white,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.nunito(
            color: AppColors.white.withValues(alpha: 0.75),
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildQuickActions() {
    final actions = [
      {'label': 'Historial', 'emoji': '📋', 'color': AppColors.info},
      {'label': 'Canjear', 'emoji': '🎁', 'color': AppColors.accentPurple},
      {'label': 'Ranking', 'emoji': '🏆', 'color': AppColors.warning},
      {'label': 'Perfil', 'emoji': '👤', 'color': AppColors.darkGreen},
    ];

    return GridView.count(
      crossAxisCount: 4,
      crossAxisSpacing: 6,
      childAspectRatio: 0.60,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: List.generate(actions.length, (i) {
        return QuickActionCard(
          label: actions[i]['label'] as String,
          emoji: actions[i]['emoji'] as String,
          color: actions[i]['color'] as Color,
          onTap: () {
            final idx = [1, 3, 2, 4][i];
            setState(() => _currentIndex = idx);
          },
        );
      }),
    );
  }

  Widget _buildRecentActivity() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _loadRecentActivity(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(12),
              child: CircularProgressIndicator(color: AppColors.primaryGreen),
            ),
          );
        }

        if (snapshot.hasError || !snapshot.hasData) {
          return Text(
            'No se pudo cargar la actividad reciente',
            style: GoogleFonts.nunito(color: AppColors.mediumText),
          );
        }

        final activities = snapshot.data!;
        if (activities.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              'Aún no tienes actividad reciente',
              style: GoogleFonts.nunito(color: AppColors.mediumText),
            ),
          );
        }

        return Column(
          children: activities.map((activity) {
            final isPositive = (activity['coins'] as int) >= 0;
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: isPositive
                          ? AppColors.primaryGreen.withValues(alpha: 0.1)
                          : AppColors.accentPurple.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Text(
                        activity['icon'] as String,
                        style: const TextStyle(fontSize: 20),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          activity['title'] as String,
                          style: GoogleFonts.nunito(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: AppColors.darkText,
                          ),
                        ),
                        Text(
                          activity['date'] as String,
                          style: GoogleFonts.nunito(
                            fontSize: 12,
                            color: AppColors.lightText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${activity['coins'] >= 0 ? '+' : '-'}${activity['coins'].abs()} 🪙',
                    style: GoogleFonts.nunito(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: isPositive
                          ? AppColors.primaryGreen
                          : AppColors.accentPurple,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Future<List<Map<String, dynamic>>> _loadRecentActivity() async {
    final deliveries =
        await _backendService.getStudentDeliveries(_currentUser.id).first;
    final redemptions =
        await _backendService.getStudentRedemptions(_currentUser.id).first;

    final activities = <Map<String, dynamic>>[];
    activities.addAll(deliveries.map((delivery) => {
          'title':
              '${delivery.quantity} ${delivery.quantity == 1 ? 'botella' : 'botellas'} de ${delivery.bottleSize}',
          'coins': delivery.coinsEarned,
          'date': DateFormat('dd/MM/yyyy').format(delivery.timestamp),
          'icon': '♻️',
          'timestamp': delivery.timestamp,
        }));
    activities.addAll(redemptions.map((redemption) => {
          'title': 'Canjeaste ${redemption.rewardName}',
          'coins': -redemption.coinsSpent,
          'date': DateFormat('dd/MM/yyyy').format(redemption.timestamp),
          'icon': '🎁',
          'timestamp': redemption.timestamp,
        }));

    activities.sort((a, b) =>
        (b['timestamp'] as DateTime).compareTo(a['timestamp'] as DateTime));
    return activities.take(5).toList();
  }

  Widget _buildEcoTip() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.accentPurple.withValues(alpha: 0.08),
            AppColors.lightPurple.withValues(alpha: 0.12),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.accentPurple.withValues(alpha: 0.15),
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          const Text('💡', style: TextStyle(fontSize: 28)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '¿Sabías que?',
                  style: GoogleFonts.nunito(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: AppColors.accentPurple,
                  ),
                ),
                Text(
                  'Una botella plástica tarda hasta 500 años en degradarse. ¡Tu reciclaje marca la diferencia!',
                  style: GoogleFonts.nunito(
                    fontSize: 13,
                    color: AppColors.mediumText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Placeholder tabs
class StudentHistoryTab extends StatelessWidget {
  const StudentHistoryTab({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: Text('Historial del estudiante')),
    );
  }
}

class StudentRankingTab extends StatelessWidget {
  const StudentRankingTab({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: Text('Ranking')));
  }
}

class StudentRewardsTab extends StatelessWidget {
  const StudentRewardsTab({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: Text('Premios')));
  }
}

class StudentProfileTab extends StatelessWidget {
  final UserModel user;
  const StudentProfileTab({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: Center(child: Text('Perfil de ${user.name}')));
  }
}
