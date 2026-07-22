// lib/features/rewards/rewards_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/constants/app_colors.dart';
import '../../models/models.dart';
import '../../services/services.dart';
import '../../widgets/widgets.dart';
import 'package:uuid/uuid.dart';
import 'package:confetti/confetti.dart';

class RewardsScreen extends StatefulWidget {
  final UserModel user;
  final String? courseId;
  const RewardsScreen({super.key, required this.user, this.courseId});

  @override
  State<RewardsScreen> createState() => _RewardsScreenState();
}

class _RewardsScreenState extends State<RewardsScreen> {
  late ConfettiController _confettiController;
  final _backendService = BackendService();
  final _authService = AuthService();
  late UserModel _currentUser;

  @override
  void initState() {
    super.initState();
    _currentUser = widget.user;
    _confettiController = ConfettiController(
      duration: const Duration(seconds: 3),
    );
    _refreshCurrentUser();
  }

  Future<void> _refreshCurrentUser() async {
    try {
      if (widget.courseId != null && widget.courseId!.isNotEmpty) {
        final course = await _backendService.getCourse(widget.courseId!);
        if (!mounted) return;
        setState(() => _currentUser = _currentUser.copyWith(
              name: course.displayName,
              grade: course.displayName,
              courseId: course.id,
              institutionId: course.institutionId,
              totalCoins: course.points,
            ));
        return;
      }
      final refreshed = await _authService.getCurrentUser();
      if (!mounted || refreshed == null) return;
      final hydratedUser = await _backendService.hydrateCourseStats(refreshed);
      if (!mounted) return;
      setState(() => _currentUser = hydratedUser);
    } catch (_) {
      // Keep the last known user when refresh fails.
    }
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundGray,
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                _buildHeader(),
                Expanded(child: _buildRewardsList()),
              ],
            ),
          ),
          // Confetti
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confettiController,
              blastDirectionality: BlastDirectionality.explosive,
              colors: const [
                AppColors.primaryGreen,
                AppColors.accentPurple,
                AppColors.gold,
                AppColors.white,
              ],
              numberOfParticles: 40,
              emissionFrequency: 0.1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      decoration: const BoxDecoration(
        gradient: AppColors.purpleGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: AppColors.white,
                ),
                onPressed: () {
                  if (_currentUser.isStudent) {
                    Navigator.pushNamedAndRemoveUntil(
                      context,
                      '/student/home',
                      (_) => false,
                      arguments: _currentUser,
                    );
                  } else {
                    Navigator.pop(context);
                  }
                },
              ),
              Expanded(
                child: Text(
                  'Tienda de Premios 🎁',
                  style: GoogleFonts.nunito(
                    color: AppColors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(width: 48),
            ],
          ),
          const SizedBox(height: 12),
          // Coin balance card
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('🪙', style: TextStyle(fontSize: 20)),
                const SizedBox(width: 8),
                Text(
                  'Mis monedas: ${_currentUser.totalCoins}',
                  style: GoogleFonts.nunito(
                    color: AppColors.white,
                    fontWeight: FontWeight.w700,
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

  Widget _buildRewardsList() {
    return StreamBuilder<List<RewardModel>>(
      stream: _backendService.getRewards(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingWidget(message: 'Cargando premios...');
        }

        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const EmptyStateWidget(
            emoji: '🎁',
            title: 'No hay premios disponibles',
            subtitle: 'El administrador pronto agregará premios.',
          );
        }

        return GridView.builder(
          padding: const EdgeInsets.all(20),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 14,
            mainAxisSpacing: 14,
            childAspectRatio: 0.72,
          ),
          itemCount: snapshot.data!.length,
          itemBuilder: (context, index) {
            return _buildRewardCard(snapshot.data![index]);
          },
        );
      },
    );
  }

  Widget _buildRewardCard(RewardModel reward) {
    final canAfford = _currentUser.totalCoins >= reward.coinsCost;
    final isAvailable = reward.isAvailable;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.07),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Image area
          Expanded(
            flex: 5,
            child: Container(
              decoration: BoxDecoration(
                color: isAvailable
                    ? AppColors.primaryGreen.withValues(alpha: 0.08)
                    : Colors.grey.shade100,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
              ),
              child: Stack(
                children: [
                  Center(
                    child: reward.imageUrl != null
                        ? ClipRRect(
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(20),
                            ),
                            child: Image.network(
                              reward.imageUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const Text(
                                '🎁',
                                style: TextStyle(fontSize: 48),
                              ),
                            ),
                          )
                        : Text(
                            _getCategoryEmoji(reward.category),
                            style: const TextStyle(fontSize: 52),
                          ),
                  ),
                  if (!isAvailable)
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.35),
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(20),
                        ),
                      ),
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.error,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'AGOTADO',
                            style: GoogleFonts.nunito(
                              color: AppColors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ),
                    ),
                  // Stock badge
                  if (isAvailable)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.darkText.withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${reward.stock} disp.',
                          style: GoogleFonts.nunito(
                            color: AppColors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

          // Info area
          Expanded(
            flex: 4,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    reward.name,
                    style: GoogleFonts.nunito(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: AppColors.darkText,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Text('🪙', style: TextStyle(fontSize: 14)),
                      const SizedBox(width: 4),
                      Text(
                        '${reward.coinsCost}',
                        style: GoogleFonts.nunito(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                          color: canAfford
                              ? AppColors.primaryGreen
                              : AppColors.error,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: isAvailable && canAfford
                          ? () => _showRedeemDialog(reward)
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: canAfford && isAvailable
                            ? AppColors.accentPurple
                            : Colors.grey.shade300,
                        foregroundColor: AppColors.white,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: canAfford && isAvailable ? 4 : 0,
                        shadowColor:
                            AppColors.accentPurple.withValues(alpha: 0.3),
                      ),
                      child: Text(
                        isAvailable
                            ? (canAfford ? 'Canjear' : 'Sin monedas')
                            : 'Agotado',
                        style: GoogleFonts.nunito(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showRedeemDialog(RewardModel reward) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _getCategoryEmoji(reward.category),
                style: const TextStyle(fontSize: 60),
              ),
              const SizedBox(height: 16),
              Text(
                '¿Canjear este premio?',
                style: GoogleFonts.nunito(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.darkText,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                reward.name,
                style: GoogleFonts.nunito(
                  fontSize: 16,
                  color: AppColors.mediumText,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.accentPurple.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('🪙', style: TextStyle(fontSize: 18)),
                    const SizedBox(width: 8),
                    Text(
                      'Costo: ${reward.coinsCost} EcoCoins',
                      style: GoogleFonts.nunito(
                        fontWeight: FontWeight.w700,
                        color: AppColors.accentPurple,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Te quedarán ${_currentUser.totalCoins - reward.coinsCost} monedas',
                style: GoogleFonts.nunito(
                  fontSize: 13,
                  color: AppColors.lightText,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        side: BorderSide(color: Colors.grey.shade300),
                      ),
                      child: Text(
                        'Cancelar',
                        style: GoogleFonts.nunito(
                          fontWeight: FontWeight.w600,
                          color: AppColors.mediumText,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        Navigator.pop(ctx);
                        await _processRedemption(reward);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accentPurple,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        '¡Canjear!',
                        style: GoogleFonts.nunito(
                          fontWeight: FontWeight.w700,
                          color: AppColors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _processRedemption(RewardModel reward) async {
    try {
      if (widget.courseId != null) {
        await _backendService.redeemCourseReward(
            courseId: widget.courseId!, rewardId: reward.id);
      } else {
        final redemption = RedemptionModel(
          id: const Uuid().v4(),
          studentId: _currentUser.id,
          studentName: _currentUser.name,
          rewardId: reward.id,
          rewardName: reward.name,
          coinsSpent: reward.coinsCost,
          timestamp: DateTime.now(),
        );
        await _backendService.redeemReward(redemption);
      }
      await _refreshCurrentUser();
      _confettiController.play();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Text('🎉', style: TextStyle(fontSize: 20)),
                const SizedBox(width: 10),
                Text(
                  '¡Premio canjeado exitosamente!',
                  style: GoogleFonts.nunito(fontWeight: FontWeight.w700),
                ),
              ],
            ),
            backgroundColor: AppColors.primaryGreen,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al canjear: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  String _getCategoryEmoji(String category) {
    const categoryEmojis = {
      'food': '🍕',
      'drink': '🧃',
      'school': '📚',
      'sport': '⚽',
      'tech': '💻',
      'art': '🎨',
      'music': '🎵',
      'general': '🎁',
    };
    return categoryEmojis[category] ?? '🎁';
  }
}
