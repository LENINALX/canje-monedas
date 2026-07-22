// lib/features/history/redemptions_history_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/constants/app_colors.dart';
import '../../models/models.dart';
import '../../services/services.dart';
import '../../widgets/widgets.dart';

class RedemptionsHistoryScreen extends StatelessWidget {
  final UserModel user;
  const RedemptionsHistoryScreen({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final backendService = BackendService();

    return Scaffold(
      backgroundColor: AppColors.backgroundGray,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            Expanded(
              child: StreamBuilder<List<RedemptionModel>>(
                stream: backendService.getStudentRedemptions(user.id),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const LoadingWidget(message: 'Cargando canjes...');
                  }
                  if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return const EmptyStateWidget(
                      emoji: '🎁',
                      title: 'Sin canjes aún',
                      subtitle: 'Cuando canjees premios aparecerán aquí.',
                    );
                  }

                  final redemptions = snapshot.data!;
                  final totalSpent = redemptions.fold<int>(
                    0,
                    (s, r) => s + r.coinsSpent,
                  );

                  return Column(
                    children: [
                      _buildSummary(totalSpent, redemptions.length),
                      Expanded(
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                          itemCount: redemptions.length,
                          itemBuilder: (_, i) =>
                              _buildRedemptionCard(redemptions[i]),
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

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      decoration: const BoxDecoration(
        gradient: AppColors.purpleGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: AppColors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 16),
              Text(
                'Historial de Canjes 🎁',
                style: GoogleFonts.nunito(
                  color: AppColors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Premios que has canjeado con tus EcoCoins',
            style: GoogleFonts.nunito(
              color: AppColors.white.withValues(alpha: 0.8),
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummary(int totalSpent, int count) {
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
          _summaryItem('🎁', '$count', 'Canjes'),
          Container(height: 40, width: 1, color: Colors.grey.shade200),
          _summaryItem('🪙', '$totalSpent', 'Monedas usadas'),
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
            color: AppColors.accentPurple,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.nunito(fontSize: 11, color: AppColors.lightText),
        ),
      ],
    );
  }

  Widget _buildRedemptionCard(RedemptionModel redemption) {
    Color statusColor;
    String statusLabel;
    String statusEmoji;

    switch (redemption.status) {
      case 'approved':
        statusColor = AppColors.primaryGreen;
        statusLabel = 'Aprobado';
        statusEmoji = '✅';
        break;
      case 'rejected':
        statusColor = AppColors.error;
        statusLabel = 'Rechazado';
        statusEmoji = '❌';
        break;
      default:
        statusColor = AppColors.warning;
        statusLabel = 'Pendiente';
        statusEmoji = '⏳';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppColors.accentPurple.withValues(alpha: 0.07),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              gradient: AppColors.purpleGradient,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Center(
              child: Text('🎁', style: TextStyle(fontSize: 26)),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  redemption.rewardName,
                  style: GoogleFonts.nunito(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: AppColors.darkText,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Text(statusEmoji, style: const TextStyle(fontSize: 12)),
                    const SizedBox(width: 4),
                    Text(
                      statusLabel,
                      style: GoogleFonts.nunito(
                        fontSize: 12,
                        color: statusColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  _formatDate(redemption.timestamp),
                  style: GoogleFonts.nunito(
                    fontSize: 11,
                    color: AppColors.lightText,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.accentPurple.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                const Text('🪙', style: TextStyle(fontSize: 14)),
                Text(
                  '-${redemption.coinsSpent}',
                  style: GoogleFonts.nunito(
                    color: AppColors.accentPurple,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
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
