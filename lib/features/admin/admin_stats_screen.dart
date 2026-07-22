// lib/features/admin/admin_stats_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../services/services.dart';
import '../../models/models.dart';
import '../../widgets/widgets.dart';

class AdminStatsScreen extends StatefulWidget {
  const AdminStatsScreen({super.key});

  @override
  State<AdminStatsScreen> createState() => _AdminStatsScreenState();
}

class _AdminStatsScreenState extends State<AdminStatsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _backendService = BackendService();
  late Future<_StatsData> _statsFuture;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _statsFuture = _loadStats();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<_StatsData> _loadStats() async {
    // Cada fuente se obtiene por separado: un catálogo de cursos vacío o una
    // respuesta secundaria no debe impedir que el administrador vea el resto.
    List<DeliveryModel> deliveries = const [];
    List<RedemptionModel> redemptions = const [];
    List<CourseModel> courses = const [];

    try {
      deliveries = await _backendService.getAllDeliveries().first;
    } catch (_) {}
    try {
      redemptions = await _backendService.getAllRedemptions().first;
    } catch (_) {}
    try {
      courses = await _backendService.getCourses(limit: 1000).first;
    } catch (_) {}

    final totalKilos =
        deliveries.fold<int>(0, (sum, item) => sum + item.quantity);
    final totalCoins =
        deliveries.fold<int>(0, (sum, item) => sum + item.coinsEarned);
    final totalCoinsSpent =
        redemptions.fold<int>(0, (sum, item) => sum + item.coinsSpent);

    return _StatsData(
      stats: {
        'totalBottles': totalKilos,
        'totalCoins': totalCoins,
        'totalDeliveries': deliveries.length,
        'totalRedemptions': redemptions.length,
        'totalCoinsSpent': totalCoinsSpent,
      },
      students: courses
          .map((course) => UserModel(
                id: course.id,
                name: course.displayName,
                email: '',
                role: AppConstants.roleStudent,
                courseId: course.id,
                institutionId: course.institutionId,
                totalCoins: course.points,
                createdAt: course.createdAt,
              ))
          .toList()
        ..sort((a, b) => b.totalCoins.compareTo(a.totalCoins)),
      deliveries: deliveries,
    );
  }

  void _refreshStats() {
    if (!mounted) return;
    setState(() => _statsFuture = _loadStats());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundGray,
      appBar: AppBar(
        title: Text(
          'Estadísticas 📊',
          style: GoogleFonts.nunito(fontWeight: FontWeight.w700),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.primaryGreen,
          labelColor: AppColors.primaryGreen,
          unselectedLabelColor: AppColors.lightText,
          labelStyle: GoogleFonts.nunito(
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
          tabs: const [
            Tab(text: 'Resumen'),
            Tab(text: 'Entregas'),
          ],
        ),
      ),
      body: FutureBuilder<_StatsData>(
        future: _statsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingWidget(message: 'Cargando estadísticas...');
          }

          if (snapshot.hasError) {
            return EmptyStateWidget(
              emoji: '!',
              title: 'No se pudieron cargar las estadísticas',
              subtitle: snapshot.error.toString(),
              actionLabel: 'Reintentar',
              onAction: _refreshStats,
            );
          }

          final data = snapshot.data ??
              const _StatsData(
                stats: {},
                students: [],
                deliveries: [],
              );

          return TabBarView(
            controller: _tabController,
            children: [
              _buildSummaryTab(data),
              _buildDeliveriesTab(data.deliveries),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSummaryTab(_StatsData data) {
    final stats = data.stats;
    final students = data.students;

    final totalKilos = stats['totalBottles'] ?? 0;
    final totalCoins = stats['totalCoins'] ?? 0;
    final totalDeliveries = stats['totalDeliveries'] ?? 0;
    final totalRedemptions = stats['totalRedemptions'] ?? 0;
    final totalCoinsSpent = stats['totalCoinsSpent'] ?? 0;
    final activeStudents = students.where((s) => s.totalCoins > 0).length;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // KPI Cards
          _buildKpiSection(
            totalBottles: totalKilos,
            totalCoins: totalCoins,
            totalDeliveries: totalDeliveries,
            totalRedemptions: totalRedemptions,
            totalCoinsSpent: totalCoinsSpent,
            activeStudents: activeStudents,
            totalStudents: students.length,
          ),

          const SizedBox(height: 24),

          // CO2 Impact
          _buildImpactCard(totalKilos),

          const SizedBox(height: 24),

          // Top 5 courses
          if (students.isNotEmpty) ...[
            Text(
              'Top 5 cursos 🏆',
              style: GoogleFonts.nunito(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.darkText,
              ),
            ),
            const SizedBox(height: 12),
            _buildTopStudents(students.take(5).toList()),
          ],

          const SizedBox(height: 24),

          // Bottle distribution pie
          Text(
            'Reciclaje registrado',
            style: GoogleFonts.nunito(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.darkText,
            ),
          ),
          const SizedBox(height: 12),
          _buildBottlePieChart(data.deliveries),
        ],
      ),
    );
  }

  Widget _buildKpiSection({
    required int totalBottles,
    required int totalCoins,
    required int totalDeliveries,
    required int totalRedemptions,
    required int totalCoinsSpent,
    required int activeStudents,
    required int totalStudents,
  }) {
    return GridView.count(
      crossAxisCount: 2,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 1.0,
      children: [
        StatCard(
          label: 'Kilogramos reciclados',
          value: '${_formatNumber(totalBottles)} kg',
          emoji: '♻️',
          color: AppColors.primaryGreen,
        ),
        StatCard(
          label: 'EcoCoins entregadas',
          value: _formatNumber(totalCoins),
          emoji: '🪙',
          color: AppColors.warning,
        ),
        StatCard(
          label: 'Entregas registradas',
          value: _formatNumber(totalDeliveries),
          emoji: '📦',
          color: AppColors.info,
        ),
        StatCard(
          label: 'Premios canjeados',
          value: _formatNumber(totalRedemptions),
          emoji: '🎁',
          color: AppColors.accentPurple,
        ),
        StatCard(
          label: 'Monedas en circulación',
          value: _formatNumber(totalCoins - totalCoinsSpent),
          emoji: '💰',
          color: AppColors.darkGreen,
        ),
        StatCard(
          label: 'Cursos activos',
          value: '$activeStudents/$totalStudents',
          emoji: '👥',
          color: AppColors.error,
        ),
      ],
    );
  }

  Widget _buildImpactCard(int totalBottles) {
    final co2Saved = (totalBottles * 0.082).toStringAsFixed(1);
    final oilSaved = (totalBottles * 0.025).toStringAsFixed(2);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1E8449), Color(0xFF2ECC71)],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryGreen.withValues(alpha: 0.3),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('🌍', style: TextStyle(fontSize: 26)),
              const SizedBox(width: 10),
              Text(
                'Impacto Ambiental',
                style: GoogleFonts.nunito(
                  color: AppColors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _impactStat('${co2Saved}kg', 'CO₂ evitado', '💨'),
              _impactStat('${oilSaved}L', 'Petróleo ahorrado', '🛢️'),
              _impactStat('$totalBottles kg', 'Reciclaje registrado', '♻️'),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Text('💡', style: TextStyle(fontSize: 14)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Cada kilogramo registrado aporta al impacto ambiental de la institución.',
                    style: GoogleFonts.nunito(
                      color: AppColors.white.withValues(alpha: 0.9),
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _impactStat(String value, String label, String emoji) {
    return Column(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 22)),
        const SizedBox(height: 4),
        Text(
          value,
          style: GoogleFonts.nunito(
            color: AppColors.white,
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.nunito(
            color: AppColors.white.withValues(alpha: 0.75),
            fontSize: 10,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildTopStudents(List<UserModel> students) {
    final maxCoins = students.isNotEmpty ? students.first.totalCoins : 1;

    return Column(
      children: students.asMap().entries.map((entry) {
        final rank = entry.key + 1;
        final student = entry.value;
        final progress = maxCoins > 0 ? student.totalCoins / maxCoins : 0.0;

        Color barColor;
        if (rank == 1) {
          barColor = AppColors.gold;
        } else if (rank == 2) {
          barColor = AppColors.silver;
        } else if (rank == 3) {
          barColor = AppColors.bronze;
        } else {
          barColor = AppColors.primaryGreen;
        }

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: barColor.withValues(alpha: 0.12),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Text(
                    rank <= 3 ? ['🥇', '🥈', '🥉'][rank - 1] : '#$rank',
                    style: TextStyle(
                      fontSize: rank <= 3 ? 22 : 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 12),
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: barColor,
                    child: Text(
                      student.initials,
                      style: GoogleFonts.nunito(
                        color: AppColors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      student.name,
                      style: GoogleFonts.nunito(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  Text(
                    '🪙 ${student.totalCoins}',
                    style: GoogleFonts.nunito(
                      color: barColor,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  backgroundColor: Colors.grey.shade100,
                  valueColor: AlwaysStoppedAnimation<Color>(barColor),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildBottlePieChart(List<DeliveryModel> deliveries) {
    final bottleCounts = <String, int>{
      'Kilogramos': deliveries.fold(0, (sum, item) => sum + item.quantity),
    };

    final total = bottleCounts.values.fold(0, (a, b) => a + b);
    if (total == 0) {
      return Container(
        height: 200,
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Center(
          child: Text(
            'Sin datos aún',
            style: TextStyle(color: AppColors.lightText),
          ),
        ),
      );
    }

    const colors = [AppColors.primaryGreen];
    const labels = ['Kilogramos'];

    return Container(
      height: 240,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: PieChart(
              PieChartData(
                sections: List.generate(labels.length, (i) {
                  final count = bottleCounts[labels[i]] ?? 0;
                  final pct = total > 0 ? count / total * 100 : 0.0;
                  return PieChartSectionData(
                    value: count.toDouble(),
                    title: '${pct.toStringAsFixed(0)}%',
                    color: colors[i],
                    radius: 65,
                    titleStyle: GoogleFonts.nunito(
                      color: AppColors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
                  );
                }),
                centerSpaceRadius: 28,
                sectionsSpace: 3,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            flex: 2,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(labels.length, (i) {
                final count = bottleCounts[labels[i]] ?? 0;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: colors[i],
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        labels[i],
                        style: GoogleFonts.nunito(
                          fontSize: 12,
                          color: AppColors.mediumText,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '$count',
                        style: GoogleFonts.nunito(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.darkText,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeliveriesTab(List<DeliveryModel> deliveries) {
    if (deliveries.isEmpty) {
      return const EmptyStateWidget(
        emoji: '📦',
        title: 'Sin entregas aún',
        subtitle: 'Las entregas registradas por profesores aparecerán aquí.',
      );
    }

    return Column(
      children: [
        // Delivery count header
        Container(
          margin: const EdgeInsets.all(16),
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${deliveries.length} entregas en total',
                style: GoogleFonts.nunito(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  color: AppColors.darkText,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryGreen.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Todas',
                  style: GoogleFonts.nunito(
                    color: AppColors.primaryGreen,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ),

        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
            itemCount: deliveries.length,
            itemBuilder: (_, i) => _buildDeliveryRow(deliveries[i]),
          ),
        ),
      ],
    );
  }

  Widget _buildDeliveryRow(DeliveryModel delivery) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.primaryGreen.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Center(
              child: Text('♻️', style: TextStyle(fontSize: 20)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  delivery.studentName,
                  style: GoogleFonts.nunito(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                Text(
                  '${delivery.quantity} kg · Docente: ${delivery.teacherName.split(' ').first}',
                  style: GoogleFonts.nunito(
                    fontSize: 11,
                    color: AppColors.lightText,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '+${delivery.coinsEarned} 🪙',
                style: GoogleFonts.nunito(
                  color: AppColors.primaryGreen,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
              Text(
                _formatDate(delivery.timestamp),
                style: GoogleFonts.nunito(
                  fontSize: 10,
                  color: AppColors.lightText,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatNumber(int n) {
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}k';
    return '$n';
  }

  String _formatDate(DateTime dt) {
    return '${dt.day}/${dt.month}/${dt.year}';
  }
}

class _StatsData {
  final Map<String, dynamic> stats;
  final List<UserModel> students;
  final List<DeliveryModel> deliveries;

  const _StatsData({
    required this.stats,
    required this.students,
    required this.deliveries,
  });
}
