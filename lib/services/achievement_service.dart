// lib/services/achievement_service.dart
import '../models/models.dart';

/// Definición de todos los logros disponibles en EcoCoins
class Achievement {
  final String id;
  final String emoji;
  final String title;
  final String description;
  final bool Function(UserModel user) condition;

  const Achievement({
    required this.id,
    required this.emoji,
    required this.title,
    required this.description,
    required this.condition,
  });
}

class AchievementService {
  static const List<Achievement> allAchievements = [
    Achievement(
      id: 'first_bottle',
      emoji: '🌱',
      title: 'Primer Reciclaje',
      description: 'Reciclaste tu primera botella plástica',
      condition: _firstBottle,
    ),
    Achievement(
      id: 'ten_bottles',
      emoji: '⭐',
      title: '10 Botellas',
      description: 'Reciclaste 10 botellas en total',
      condition: _tenBottles,
    ),
    Achievement(
      id: 'fifty_bottles',
      emoji: '🏅',
      title: '50 Botellas',
      description: 'Reciclaste 50 botellas — ¡Increíble!',
      condition: _fiftyBottles,
    ),
    Achievement(
      id: 'hundred_bottles',
      emoji: '🌍',
      title: 'Eco Campeón',
      description: 'Reciclaste 100 botellas. ¡Eres un héroe ambiental!',
      condition: _hundredBottles,
    ),
    Achievement(
      id: 'first_coins',
      emoji: '🪙',
      title: 'Primera Moneda',
      description: 'Ganaste tus primeras EcoCoins',
      condition: _firstCoins,
    ),
    Achievement(
      id: 'fifty_coins',
      emoji: '💰',
      title: '50 EcoCoins',
      description: 'Acumulaste 50 EcoCoins',
      condition: _fiftyCoins,
    ),
    Achievement(
      id: 'hundred_coins',
      emoji: '💎',
      title: '100 EcoCoins',
      description: 'Acumulaste 100 EcoCoins',
      condition: _hundredCoins,
    ),
    Achievement(
      id: 'five_hundred_coins',
      emoji: '👑',
      title: 'Rey del Reciclaje',
      description: 'Acumulaste 500 EcoCoins — ¡Leyenda!',
      condition: _fiveHundredCoins,
    ),
  ];

  static bool _firstBottle(UserModel u) => u.totalBottles >= 1;
  static bool _tenBottles(UserModel u) => u.totalBottles >= 10;
  static bool _fiftyBottles(UserModel u) => u.totalBottles >= 50;
  static bool _hundredBottles(UserModel u) => u.totalBottles >= 100;
  static bool _firstCoins(UserModel u) => u.totalCoins >= 1;
  static bool _fiftyCoins(UserModel u) => u.totalCoins >= 50;
  static bool _hundredCoins(UserModel u) => u.totalCoins >= 100;
  static bool _fiveHundredCoins(UserModel u) => u.totalCoins >= 500;

  /// Retorna todos los logros con su estado (desbloqueado o no)
  static List<Map<String, dynamic>> getAchievementsStatus(UserModel user) {
    return allAchievements.map((a) {
      return {'achievement': a, 'earned': a.condition(user)};
    }).toList();
  }

  /// Retorna los logros desbloqueados
  static List<Achievement> getEarned(UserModel user) {
    return allAchievements.where((a) => a.condition(user)).toList();
  }

  /// Retorna los logros NO desbloqueados
  static List<Achievement> getPending(UserModel user) {
    return allAchievements.where((a) => !a.condition(user)).toList();
  }

  /// Verifica si hay nuevos logros al actualizar el usuario
  static List<Achievement> checkNewAchievements(
    UserModel oldUser,
    UserModel newUser,
  ) {
    final newlyUnlocked = <Achievement>[];
    for (final a in allAchievements) {
      final wasEarned = a.condition(oldUser);
      final isEarned = a.condition(newUser);
      if (!wasEarned && isEarned) {
        newlyUnlocked.add(a);
      }
    }
    return newlyUnlocked;
  }

  /// Progreso del estudiante (porcentaje de logros obtenidos)
  static double getProgress(UserModel user) {
    final earned = getEarned(user).length;
    return earned / allAchievements.length;
  }
}
