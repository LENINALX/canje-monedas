// lib/features/admin/admin_redemptions_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/constants/app_colors.dart';
import '../../models/models.dart';
import '../../services/services.dart';
import '../../widgets/widgets.dart';

class AdminRedemptionsScreen extends StatefulWidget {
  const AdminRedemptionsScreen({super.key});

  @override
  State<AdminRedemptionsScreen> createState() => _AdminRedemptionsScreenState();
}

class _AdminRedemptionsScreenState extends State<AdminRedemptionsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _service = BackendService();
  late Future<List<RedemptionModel>> _redemptionsFuture;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _redemptionsFuture = _loadRedemptions();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<List<RedemptionModel>> _loadRedemptions() =>
      _service.getAllRedemptions().first;

  void _refreshRedemptions() {
    if (!mounted) return;
    setState(() {
      _redemptionsFuture = _loadRedemptions();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundGray,
      appBar: AppBar(
        title: Text(
          'Canjes de Premios 🎁',
          style: GoogleFonts.nunito(fontWeight: FontWeight.w700),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.accentPurple,
          labelColor: AppColors.accentPurple,
          unselectedLabelColor: AppColors.lightText,
          labelStyle: GoogleFonts.nunito(
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
          tabs: const [
            Tab(text: '⏳ Pendientes'),
            Tab(text: '✅ Aprobados'),
            Tab(text: '❌ Rechazados'),
          ],
        ),
      ),
      body: FutureBuilder<List<RedemptionModel>>(
        future: _redemptionsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingWidget(message: 'Cargando canjes...');
          }

          if (snapshot.hasError) {
            return EmptyStateWidget(
              emoji: '!',
              title: 'No se pudieron cargar los canjes',
              subtitle: snapshot.error.toString(),
              actionLabel: 'Reintentar',
              onAction: _refreshRedemptions,
            );
          }

          final redemptions = snapshot.data ?? [];
          return TabBarView(
            controller: _tabController,
            children: [
              _buildRedemptionsList(redemptions, 'pending'),
              _buildRedemptionsList(redemptions, 'approved'),
              _buildRedemptionsList(redemptions, 'rejected'),
            ],
          );
        },
      ),
    );
  }

  Widget _buildRedemptionsList(
    List<RedemptionModel> sourceRedemptions,
    String status,
  ) {
    final redemptions = sourceRedemptions
        .where((redemption) => redemption.status == status)
        .toList();

    if (redemptions.isEmpty) {
      return EmptyStateWidget(
        emoji: status == 'pending'
            ? '⏳'
            : status == 'approved'
                ? '✅'
                : '❌',
        title: 'Sin canjes ${_statusLabel(status)}s',
        subtitle: 'Los canjes ${_statusLabel(status)}s aparecerán aquí.',
      );
    }

    return Column(
      children: [
        // Summary strip
        Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(14),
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
                '${redemptions.length} canjes',
                style: GoogleFonts.nunito(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
              Text(
                '🪙 ${redemptions.fold(0, (s, r) => s + r.coinsSpent)} monedas',
                style: GoogleFonts.nunito(
                  color: AppColors.accentPurple,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),

        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
            itemCount: redemptions.length,
            itemBuilder: (_, i) => _buildRedemptionCard(redemptions[i]),
          ),
        ),
      ],
    );
  }

  Widget _buildRedemptionCard(RedemptionModel redemption) {
    final isPending = redemption.status == 'pending';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: isPending
            ? Border.all(
                color: AppColors.warning.withValues(alpha: 0.4),
                width: 1.5,
              )
            : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.accentPurple.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Center(
                  child: Text('🎁', style: TextStyle(fontSize: 24)),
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
                    Text(
                      '👤 ${redemption.studentName}',
                      style: GoogleFonts.nunito(
                        fontSize: 12,
                        color: AppColors.mediumText,
                      ),
                    ),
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
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _studentInfoButton(redemption),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.accentPurple.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '🪙 ${redemption.coinsSpent}',
                      style: GoogleFonts.nunito(
                        color: AppColors.accentPurple,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  _statusBadge(redemption.status),
                ],
              ),
            ],
          ),

          // Action buttons for pending
          if (isPending) ...[
            const SizedBox(height: 12),
            Divider(height: 1, color: Colors.grey.shade100),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _updateStatus(redemption.id, 'rejected'),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: AppColors.error,
                      size: 16,
                    ),
                    label: Text(
                      'Rechazar',
                      style: GoogleFonts.nunito(
                        color: AppColors.error,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      side: BorderSide(
                        color: AppColors.error.withValues(alpha: 0.4),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _updateStatus(redemption.id, 'approved'),
                    icon: const Icon(
                      Icons.check_rounded,
                      color: AppColors.white,
                      size: 16,
                    ),
                    label: Text(
                      'Aprobar',
                      style: GoogleFonts.nunito(
                        color: AppColors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryGreen,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      elevation: 4,
                      shadowColor: AppColors.primaryGreen.withValues(
                        alpha: 0.3,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _studentInfoButton(RedemptionModel redemption) {
    return InkWell(
      borderRadius: BorderRadius.circular(99),
      onTap: () => _showStudentInfo(redemption),
      child: Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: AppColors.info.withValues(alpha: 0.12),
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.info_outline_rounded,
          size: 14,
          color: AppColors.info,
        ),
      ),
    );
  }

  Future<void> _showStudentInfo(RedemptionModel redemption) async {
    await showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(
            'Curso',
            style: GoogleFonts.nunito(fontWeight: FontWeight.w700),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Curso: ${redemption.studentName}',
                style: GoogleFonts.nunito(fontSize: 14),
              ),
              const SizedBox(height: 8),
              Text(
                'Premio: ${redemption.rewardName}',
                style: GoogleFonts.nunito(fontSize: 14),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'Cerrar',
                style: GoogleFonts.nunito(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _statusBadge(String status) {
    Color color;
    String label;
    switch (status) {
      case 'approved':
        color = AppColors.primaryGreen;
        label = '✅ Aprobado';
        break;
      case 'rejected':
        color = AppColors.error;
        label = '❌ Rechazado';
        break;
      default:
        color = AppColors.warning;
        label = '⏳ Pendiente';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: GoogleFonts.nunito(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 10,
        ),
      ),
    );
  }

  Future<void> _updateStatus(String id, String newStatus) async {
    try {
      await _service.updateRedemptionStatus(id, newStatus);

      if (mounted) {
        _refreshRedemptions();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              newStatus == 'approved'
                  ? '✅ Canje aprobado'
                  : '❌ Canje rechazado',
              style: GoogleFonts.nunito(fontWeight: FontWeight.w600),
            ),
            backgroundColor: newStatus == 'approved'
                ? AppColors.primaryGreen
                : AppColors.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'approved':
        return 'aprobado';
      case 'rejected':
        return 'rechazado';
      default:
        return 'pendiente';
    }
  }

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inDays == 0) {
      return 'Hoy ${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';
    }
    if (diff.inDays == 1) {
      return 'Ayer';
    }
    return '${dt.day}/${dt.month}/${dt.year}';
  }
}
