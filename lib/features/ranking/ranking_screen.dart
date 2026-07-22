// lib/features/ranking/ranking_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/constants/app_colors.dart';
import '../../models/models.dart';
import '../../services/services.dart';

class RankingScreen extends StatelessWidget {
  final String? institutionId;
  final UserModel? user;

  const RankingScreen({super.key, this.institutionId, this.user});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundGray,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            Expanded(child: _buildRankingList()),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      decoration: const BoxDecoration(
        gradient: AppColors.primaryGradient,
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
                  if (user?.isStudent ?? false) {
                    Navigator.pushNamedAndRemoveUntil(
                      context,
                      '/student/home',
                      (_) => false,
                      arguments: user,
                    );
                    return;
                  }

                  Navigator.pop(context);
                },
              ),
              Expanded(
                child: Text(
                  'Ranking EcoCoins 🏆',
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
          const SizedBox(height: 8),
          Text(
            'Los mejores recicladores de la institución',
            style: GoogleFonts.nunito(
              color: AppColors.white.withValues(alpha: 0.8),
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRankingList() {
    final backendService = BackendService();
    final isStudentCourseRanking = user != null &&
        user!.isStudent &&
        (user!.courseId?.isNotEmpty ?? false);
    return FutureBuilder<List<UserModel>>(
      future: _loadRankingData(
        backendService,
        isStudentCourseRanking: isStudentCourseRanking,
      ),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primaryGreen),
          );
        }

        if (snapshot.hasError) {
          return _buildErrorState(snapshot.error.toString());
        }

        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return _buildEmptyRanking();
        }

        final students = snapshot.data!;
        final topCoins = students.first.totalCoins;

        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
          itemCount: students.length,
          itemBuilder: (context, index) {
            return _buildRankingItem(students[index], index + 1, topCoins);
          },
        );
      },
    );
  }

  Future<List<UserModel>> _loadRankingData(
    BackendService backendService, {
    required bool isStudentCourseRanking,
  }) async {
    if (institutionId != null && institutionId!.isNotEmpty) {
      return backendService.getCourseRankingByInstitution(
        institutionId!,
        limit: 30,
      );
    }

    if (isStudentCourseRanking) {
      try {
        final byCourse = await backendService
            .getCourseRanking(user!.courseId!, limit: 30)
            .first;
        if (byCourse.isNotEmpty) {
          return byCourse;
        }
      } catch (_) {
        // Fall back to general ranking below.
      }
    }

    try {
      final generalRanking = await backendService
          .getRanking(limit: 30, institutionId: institutionId)
          .first;
      if (generalRanking.isNotEmpty) {
        return generalRanking;
      }
    } catch (_) {
      // Fallback handled below for student sessions without ranking permissions.
    }

    if (user != null && user!.isStudent) {
      return <UserModel>[user!];
    }

    return <UserModel>[];
  }

  Widget _buildRankingItem(UserModel user, int rank, int topCoins) {
    Color rankColor;
    String rankEmoji;

    if (rank == 1) {
      rankColor = AppColors.gold;
      rankEmoji = '🥇';
    } else if (rank == 2) {
      rankColor = AppColors.silver;
      rankEmoji = '🥈';
    } else if (rank == 3) {
      rankColor = AppColors.bronze;
      rankEmoji = '🥉';
    } else {
      rankColor = AppColors.lightText;
      rankEmoji = '#$rank';
    }

    final progressPercent = topCoins > 0 ? user.totalCoins / topCoins : 0.0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: rank <= 3
            ? Border.all(color: rankColor.withValues(alpha: 0.4), width: 2)
            : null,
        boxShadow: [
          BoxShadow(
            color: rank <= 3
                ? rankColor.withValues(alpha: 0.15)
                : Colors.black.withValues(alpha: 0.05),
            blurRadius: rank <= 3 ? 16 : 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Rank badge
              SizedBox(
                width: 36,
                child: rank <= 3
                    ? Text(rankEmoji, style: const TextStyle(fontSize: 28))
                    : Text(
                        '#$rank',
                        style: GoogleFonts.nunito(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.lightText,
                        ),
                      ),
              ),
              const SizedBox(width: 12),

              // Avatar
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  gradient: rank <= 3
                      ? LinearGradient(
                          colors: [rankColor, rankColor.withValues(alpha: 0.7)],
                        )
                      : AppColors.primaryGradient,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    user.initials,
                    style: GoogleFonts.nunito(
                      color: AppColors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.name,
                      style: GoogleFonts.nunito(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: AppColors.darkText,
                      ),
                    ),
                    if (user.grade != null)
                      Text(
                        user.grade!,
                        style: GoogleFonts.nunito(
                          fontSize: 12,
                          color: AppColors.lightText,
                        ),
                      ),
                  ],
                ),
              ),

              // Coins
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${user.totalCoins}',
                    style: GoogleFonts.nunito(
                      fontWeight: FontWeight.w800,
                      fontSize: 20,
                      color: rank <= 3 ? rankColor : AppColors.primaryGreen,
                    ),
                  ),
                  Text(
                    '🪙 EcoCoins',
                    style: GoogleFonts.nunito(
                      fontSize: 11,
                      color: AppColors.lightText,
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Progress bar
          Row(
            children: [
              const SizedBox(width: 48),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: progressPercent,
                    minHeight: 7,
                    backgroundColor: Colors.grey.shade100,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      rank <= 3 ? rankColor : AppColors.primaryGreen,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '${(progressPercent * 100).round()}%',
                style: GoogleFonts.nunito(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.lightText,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyRanking() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('🏆', style: TextStyle(fontSize: 64)),
          const SizedBox(height: 16),
          Text(
            'Aún no hay recicladores',
            style: GoogleFonts.nunito(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.darkText,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '¡Sé el primero en reciclar y ganar EcoCoins!',
            style: GoogleFonts.nunito(
              color: AppColors.mediumText,
              fontSize: 14,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('!', style: TextStyle(fontSize: 56)),
            const SizedBox(height: 16),
            Text(
              'No se pudo cargar el ranking',
              style: GoogleFonts.nunito(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.darkText,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: GoogleFonts.nunito(
                color: AppColors.mediumText,
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
