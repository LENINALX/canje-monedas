// lib/features/admin/admin_rewards_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:uuid/uuid.dart';
import '../../core/constants/app_colors.dart';
import '../../models/models.dart';
import '../../services/services.dart';
import '../../widgets/widgets.dart';

class AdminRewardsScreen extends StatefulWidget {
  const AdminRewardsScreen({super.key});

  @override
  State<AdminRewardsScreen> createState() => _AdminRewardsScreenState();
}

class _AdminRewardsScreenState extends State<AdminRewardsScreen> {
  final _backendService = BackendService();
  int _refreshVersion = 0;
  final Map<String, RewardModel> _localRewardStates = {};

  final List<Map<String, String>> _categories = [
    {'key': 'food', 'label': 'Comida', 'emoji': '🍕'},
    {'key': 'drink', 'label': 'Bebida', 'emoji': '🧃'},
    {'key': 'school', 'label': 'Útiles', 'emoji': '📚'},
    {'key': 'sport', 'label': 'Deporte', 'emoji': '⚽'},
    {'key': 'tech', 'label': 'Tecnología', 'emoji': '💻'},
    {'key': 'art', 'label': 'Arte', 'emoji': '🎨'},
    {'key': 'music', 'label': 'Música', 'emoji': '🎵'},
    {'key': 'general', 'label': 'General', 'emoji': '🎁'},
  ];

  Future<void> _setRewardActive(RewardModel reward, bool isActive) async {
    try {
      await _backendService.updateReward(reward.id, {'isActive': isActive});
      if (!mounted) return;
      setState(() {
        _localRewardStates[reward.id] = _copyRewardWithActive(reward, isActive);
        _refreshVersion++;
      });
      _showSnack(isActive ? 'Premio activado' : 'Premio desactivado');
    } catch (error) {
      if (!mounted) return;
      _showSnack('No se pudo actualizar el premio: $error', isError: true);
    }
  }

  RewardModel _copyRewardWithActive(RewardModel reward, bool isActive) {
    return RewardModel(
      id: reward.id,
      name: reward.name,
      description: reward.description,
      coinsCost: reward.coinsCost,
      stock: reward.stock,
      imageUrl: reward.imageUrl,
      category: reward.category,
      isActive: isActive,
      createdAt: reward.createdAt,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundGray,
      appBar: AppBar(
        title: Text(
          'Premios',
          style: GoogleFonts.nunito(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.add_circle_rounded,
              color: AppColors.accentPurple,
            ),
            onPressed: _showAddRewardDialog,
            tooltip: 'Agregar premio',
          ),
        ],
      ),
      body: StreamBuilder<List<RewardModel>>(
        key: ValueKey('rewards-$_refreshVersion'),
        stream: _backendService.getAllRewards(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingWidget(message: 'Cargando premios...');
          }

          final rewardsById = <String, RewardModel>{
            for (final reward in snapshot.data ?? []) reward.id: reward,
            ..._localRewardStates,
          };
          final rewards = rewardsById.values.toList()
            ..sort((a, b) => a.name.compareTo(b.name));

          if (rewards.isEmpty) {
            return EmptyStateWidget(
              emoji: '🎁',
              title: 'Sin premios',
              subtitle: 'Agrega premios para que los estudiantes los canjeen.',
              onAction: _showAddRewardDialog,
              actionLabel: '+ Agregar Premio',
            );
          }

          return Column(
            children: [
              // Stats strip
              _buildStatsStrip(rewards),
              // List
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                  itemCount: rewards.length,
                  itemBuilder: (_, i) => _buildRewardCard(rewards[i]),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStatsStrip(List<RewardModel> rewards) {
    final active = rewards.where((r) => r.isActive).length;
    final outOfStock = rewards.where((r) => r.stock == 0).length;
    final totalStock = rewards.fold<int>(0, (s, r) => s + r.stock);

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _statChip('Total', '${rewards.length}', '🎁', AppColors.accentPurple),
          _statChip('Activos', '$active', '✅', AppColors.primaryGreen),
          _statChip('Agotados', '$outOfStock', '❌', AppColors.error),
          _statChip('En stock', '$totalStock', '📦', AppColors.info),
        ],
      ),
    );
  }

  Widget _statChip(String label, String value, String emoji, Color color) {
    return Column(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 18)),
        Text(
          value,
          style: GoogleFonts.nunito(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.nunito(fontSize: 10, color: AppColors.lightText),
        ),
      ],
    );
  }

  Widget _buildRewardCard(RewardModel reward) {
    final catInfo = _categories.firstWhere(
      (c) => c['key'] == reward.category,
      orElse: () => {'key': 'general', 'label': 'General', 'emoji': '🎁'},
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                // Icon
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: reward.isActive
                        ? AppColors.accentPurple.withValues(alpha: 0.1)
                        : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Center(
                    child: Text(
                      catInfo['emoji']!,
                      style: TextStyle(
                        fontSize: 30,
                        color: reward.isActive ? null : Colors.grey,
                      ),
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
                        reward.name,
                        style: GoogleFonts.nunito(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                          color: reward.isActive
                              ? AppColors.darkText
                              : AppColors.lightText,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        reward.description,
                        style: GoogleFonts.nunito(
                          fontSize: 12,
                          color: AppColors.lightText,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.accentPurple.withValues(
                                alpha: 0.1,
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '🪙 ${reward.coinsCost}',
                              style: GoogleFonts.nunito(
                                color: AppColors.accentPurple,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: reward.stock > 0
                                  ? AppColors.primaryGreen.withValues(
                                      alpha: 0.1,
                                    )
                                  : AppColors.error.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              reward.stock > 0
                                  ? 'Stock: ${reward.stock}'
                                  : 'Agotado',
                              style: GoogleFonts.nunito(
                                color: reward.stock > 0
                                    ? AppColors.primaryGreen
                                    : AppColors.error,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Actions
                Column(
                  children: [
                    Switch(
                      value: reward.isActive,
                      activeThumbColor: AppColors.primaryGreen,
                      onChanged: (val) => _setRewardActive(reward, val),
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 12),
            Divider(height: 1, color: Colors.grey.shade100),
            const SizedBox(height: 10),

            // Action buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _showEditRewardDialog(reward),
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: Text(
                      'Editar',
                      style: GoogleFonts.nunito(fontWeight: FontWeight.w600),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.info,
                      side: BorderSide(
                        color: AppColors.info.withValues(alpha: 0.4),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _showRestockDialog(reward),
                    icon: const Icon(Icons.inventory_2_outlined, size: 16),
                    label: Text(
                      'Stock',
                      style: GoogleFonts.nunito(fontWeight: FontWeight.w600),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primaryGreen,
                      side: BorderSide(
                        color: AppColors.primaryGreen.withValues(alpha: 0.4),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton(
                  onPressed: () => _confirmDelete(reward),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: BorderSide(
                      color: AppColors.error.withValues(alpha: 0.4),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  child: const Icon(Icons.delete_outline_rounded, size: 18),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showAddRewardDialog() {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final coinsCtrl = TextEditingController();
    final stockCtrl = TextEditingController();
    String selectedCategory = 'general';
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Row(
            children: [
              const Text('🎁', style: TextStyle(fontSize: 26)),
              const SizedBox(width: 10),
              Text(
                'Nuevo Premio',
                style: GoogleFonts.nunito(
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Category chips
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _categories.map((cat) {
                      final isSelected = selectedCategory == cat['key'];
                      return GestureDetector(
                        onTap: () => setDialogState(
                          () => selectedCategory = cat['key']!,
                        ),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.accentPurple
                                : AppColors.backgroundGray,
                            borderRadius: BorderRadius.circular(20),
                            border: isSelected
                                ? null
                                : Border.all(color: Colors.grey.shade300),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                cat['emoji']!,
                                style: const TextStyle(fontSize: 14),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                cat['label']!,
                                style: GoogleFonts.nunito(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: isSelected
                                      ? AppColors.white
                                      : AppColors.mediumText,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),

                  _formField(
                    nameCtrl,
                    'Nombre del premio',
                    validator: (v) => v!.isEmpty ? 'Requerido' : null,
                  ),
                  const SizedBox(height: 10),
                  _formField(descCtrl, 'Descripción'),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _formField(
                          coinsCtrl,
                          '🪙 Costo',
                          inputType: TextInputType.number,
                          validator: (v) => v!.isEmpty ? 'Requerido' : null,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _formField(
                          stockCtrl,
                          '📦 Stock',
                          inputType: TextInputType.number,
                          validator: (v) => v!.isEmpty ? 'Requerido' : null,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(
                'Cancelar',
                style: GoogleFonts.nunito(color: AppColors.mediumText),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                final reward = RewardModel(
                  id: const Uuid().v4(),
                  name: nameCtrl.text,
                  description: descCtrl.text,
                  coinsCost: int.tryParse(coinsCtrl.text) ?? 0,
                  stock: int.tryParse(stockCtrl.text) ?? 0,
                  category: selectedCategory,
                  createdAt: DateTime.now(),
                );
                Navigator.pop(ctx);
                await _backendService.createReward(reward);
                if (!mounted) return;
                setState(() => _refreshVersion++);
                _showSnack('🎁 Premio creado exitosamente');
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accentPurple,
              ),
              child: Text(
                'Crear',
                style: GoogleFonts.nunito(
                  color: AppColors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditRewardDialog(RewardModel reward) {
    final nameCtrl = TextEditingController(text: reward.name);
    final descCtrl = TextEditingController(text: reward.description);
    final coinsCtrl = TextEditingController(text: reward.coinsCost.toString());

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          'Editar premio',
          style: GoogleFonts.nunito(fontWeight: FontWeight.w700),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _formField(nameCtrl, 'Nombre'),
            const SizedBox(height: 10),
            _formField(descCtrl, 'Descripción'),
            const SizedBox(height: 10),
            _formField(
              coinsCtrl,
              '🪙 Costo en monedas',
              inputType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await _backendService.updateReward(reward.id, {
                'name': nameCtrl.text,
                'description': descCtrl.text,
                'coinsCost': int.tryParse(coinsCtrl.text) ?? reward.coinsCost,
              });
              if (!mounted) return;
              setState(() => _refreshVersion++);
              _showSnack('✅ Premio actualizado');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryGreen,
            ),
            child: Text(
              'Guardar',
              style: GoogleFonts.nunito(
                color: AppColors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showRestockDialog(RewardModel reward) {
    final stockCtrl = TextEditingController(text: reward.stock.toString());

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          'Actualizar stock',
          style: GoogleFonts.nunito(fontWeight: FontWeight.w700),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Premio: ${reward.name}',
              style: GoogleFonts.nunito(color: AppColors.mediumText),
            ),
            const SizedBox(height: 14),
            _formField(
              stockCtrl,
              '📦 Nuevo stock',
              inputType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              final newStock = int.tryParse(stockCtrl.text) ?? reward.stock;
              Navigator.pop(ctx);
              await _backendService.updateReward(reward.id, {
                'stock': newStock,
              });
              if (!mounted) return;
              setState(() => _refreshVersion++);
              _showSnack('📦 Stock actualizado a $newStock');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryGreen,
            ),
            child: Text(
              'Actualizar',
              style: GoogleFonts.nunito(
                color: AppColors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(RewardModel reward) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('⚠️ Eliminar premio'),
        content: Text(
          '¿Eliminar "${reward.name}"? Los estudiantes ya no podrán canjearlo.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await _backendService.deleteReward(reward.id);
              if (!mounted) return;
              setState(() => _refreshVersion++);
              _showSnack('Premio eliminado');
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: Text(
              'Eliminar',
              style: GoogleFonts.nunito(
                color: AppColors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _formField(
    TextEditingController ctrl,
    String hint, {
    TextInputType? inputType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: ctrl,
      keyboardType: inputType,
      validator: validator,
      decoration: InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: AppColors.backgroundGray,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.accentPurple, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
      ),
    );
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          msg,
          style: GoogleFonts.nunito(fontWeight: FontWeight.w600),
        ),
        backgroundColor: isError ? AppColors.error : AppColors.primaryGreen,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
