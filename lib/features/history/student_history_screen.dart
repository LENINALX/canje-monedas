// lib/features/history/student_history_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../models/models.dart';
import '../../services/services.dart';
import '../../widgets/widgets.dart';

class StudentHistoryScreen extends StatelessWidget {
  final UserModel user;
  final String? courseId;
  const StudentHistoryScreen({super.key, required this.user, this.courseId});

  @override
  Widget build(BuildContext context) {
    final backendService = BackendService();

    return Scaffold(
      backgroundColor: AppColors.backgroundGray,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context, user),
            Expanded(
              child: StreamBuilder<List<DeliveryModel>>(
                stream: courseId == null
                    ? backendService.getStudentDeliveries(user.id)
                    : backendService.getCourseDeliveries(courseId!),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const LoadingWidget(
                      message: 'Cargando historial...',
                    );
                  }
                  if (snapshot.hasError) {
                    return EmptyStateWidget(
                      emoji: '!',
                      title: 'No se pudo cargar tu historial',
                      subtitle: snapshot.error.toString(),
                    );
                  }
                  if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return const EmptyStateWidget(
                      emoji: '♻️',
                      title: 'Sin entregas aún',
                      subtitle:
                          'Empieza a reciclar botellas para acumular EcoCoins.',
                    );
                  }

                  final deliveries = snapshot.data!;
                  final totalCoins = deliveries.fold<int>(
                    0,
                    (sum, d) => sum + d.coinsEarned,
                  );
                  final totalBottles = deliveries.fold<int>(
                    0,
                    (sum, d) => sum + d.quantity,
                  );

                  return Column(
                    children: [
                      _buildSummaryStrip(
                        totalCoins,
                        totalBottles,
                        deliveries.length,
                      ),
                      Expanded(
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                          itemCount: deliveries.length,
                          itemBuilder: (ctx, i) =>
                              _buildDeliveryCard(deliveries[i]),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, UserModel user) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      decoration: const BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.pushNamedAndRemoveUntil(
                  context,
                  '/student/home',
                  (_) => false,
                  arguments: user,
                ),
                child: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: AppColors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 16),
              Text(
                'Mi Historial ♻️',
                style: GoogleFonts.nunito(
                  color: AppColors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Todas tus entregas de botellas recicladas',
            style: GoogleFonts.nunito(
              color: AppColors.white.withValues(alpha: 0.8),
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryStrip(
    int totalCoins,
    int totalBottles,
    int totalDeliveries,
  ) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _summaryItem('🪙', '$totalCoins', 'EcoCoins'),
          _divider(),
          _summaryItem('🍼', '$totalBottles', 'Botellas'),
          _divider(),
          _summaryItem('📋', '$totalDeliveries', 'Entregas'),
        ],
      ),
    );
  }

  Widget _summaryItem(String emoji, String value, String label) {
    return Column(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 22)),
        const SizedBox(height: 4),
        Text(
          value,
          style: GoogleFonts.nunito(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: AppColors.primaryGreen,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.nunito(fontSize: 11, color: AppColors.lightText),
        ),
      ],
    );
  }

  Widget _divider() {
    return Container(height: 40, width: 1, color: Colors.grey.shade200);
  }

  Widget _buildDeliveryCard(DeliveryModel delivery) {
    final bottleData = AppConstants.bottleSizes[delivery.bottleSize];

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryGreen.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          // Bottle icon
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: Text(
                bottleData?['icon'] ?? '♻️',
                style: const TextStyle(fontSize: 26),
              ),
            ),
          ),
          const SizedBox(width: 14),

          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${delivery.quantity}x Botella ${bottleData?['label'] ?? delivery.bottleSize}',
                  style: GoogleFonts.nunito(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: AppColors.darkText,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    const Icon(
                      Icons.person_outline_rounded,
                      size: 13,
                      color: AppColors.lightText,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      delivery.teacherName,
                      style: GoogleFonts.nunito(
                        fontSize: 12,
                        color: AppColors.lightText,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    const Icon(
                      Icons.schedule_rounded,
                      size: 13,
                      color: AppColors.lightText,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _formatDate(delivery.timestamp),
                      style: GoogleFonts.nunito(
                        fontSize: 12,
                        color: AppColors.lightText,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Coins earned
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryGreen.withValues(alpha: 0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              children: [
                const Text('🪙', style: TextStyle(fontSize: 16)),
                Text(
                  '+${delivery.coinsEarned}',
                  style: GoogleFonts.nunito(
                    color: AppColors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 60) return 'Hace ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'Hace ${diff.inHours}h';
    if (diff.inDays == 1) return 'Ayer';
    if (diff.inDays < 7) return 'Hace ${diff.inDays} días';
    return '${dt.day}/${dt.month}/${dt.year}';
  }
}
