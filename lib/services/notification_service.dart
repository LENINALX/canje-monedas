// lib/services/notification_service.dart
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Servicio de notificaciones locales para EcoCoins
/// Agrega a pubspec.yaml:
/// flutter_local_notifications: ^16.3.2
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  // ─── Inicialización ───────────────────────────────────────────────────────
  Future<void> initialize() async {
    if (_initialized) return;

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTap,
    );

    _initialized = true;
  }

  void _onNotificationTap(NotificationResponse response) {
    // Manejar tap en notificación
    debugPrint('Notification tapped: ${response.payload}');
  }

  // ─── Notificación: monedas ganadas ────────────────────────────────────────
  Future<void> showCoinsEarned({
    required int coinsEarned,
    required int totalCoins,
    required String studentName,
  }) async {
    await _plugin.show(
      1,
      '🪙 ¡Ganaste $coinsEarned EcoCoins!',
      '$studentName ahora tiene $totalCoins monedas en total.',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'coins_channel',
          'EcoCoins Ganadas',
          channelDescription:
              'Notificaciones cuando un estudiante gana EcoCoins',
          importance: Importance.high,
          priority: Priority.high,
          color: Color(0xFF2ECC71),
          icon: '@mipmap/ic_launcher',
          playSound: true,
          enableVibration: true,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: 'coins_earned',
    );
  }

  // ─── Notificación: premio canjeado ────────────────────────────────────────
  Future<void> showRewardRedeemed({
    required String rewardName,
    required int coinsSpent,
    required int remainingCoins,
  }) async {
    await _plugin.show(
      2,
      '🎁 ¡Premio canjeado!',
      '$rewardName · Te quedan $remainingCoins EcoCoins.',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'rewards_channel',
          'Premios Canjeados',
          channelDescription: 'Notificaciones de canjes de premios',
          importance: Importance.high,
          priority: Priority.high,
          color: Color(0xFF8E44AD),
          icon: '@mipmap/ic_launcher',
        ),
        iOS: DarwinNotificationDetails(presentAlert: true, presentBadge: true),
      ),
      payload: 'reward_redeemed',
    );
  }

  // ─── Notificación: recordatorio de reciclaje ──────────────────────────────
  Future<void> showRecyclingReminder() async {
    await _plugin.show(
      3,
      '♻️ ¡No olvides reciclar hoy!',
      'Entrega tus botellas y acumula más EcoCoins.',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'reminder_channel',
          'Recordatorios',
          channelDescription: 'Recordatorios de reciclaje diario',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          color: Color(0xFF2ECC71),
        ),
        iOS: DarwinNotificationDetails(),
      ),
      payload: 'recycling_reminder',
    );
  }

  // ─── Notificación: logro desbloqueado ────────────────────────────────────
  Future<void> showAchievementUnlocked({
    required String achievementName,
    required String description,
  }) async {
    await _plugin.show(
      4,
      '🏆 ¡Logro desbloqueado!',
      '$achievementName — $description',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'achievements_channel',
          'Logros',
          channelDescription: 'Notificaciones de logros desbloqueados',
          importance: Importance.high,
          priority: Priority.high,
          color: Color(0xFFFFD700),
          icon: '@mipmap/ic_launcher',
          playSound: true,
        ),
        iOS: DarwinNotificationDetails(presentAlert: true, presentSound: true),
      ),
      payload: 'achievement_unlocked',
    );
  }

  // ─── Cancelar todas ───────────────────────────────────────────────────────
  Future<void> cancelAll() async {
    await _plugin.cancelAll();
  }

  Future<void> cancel(int id) async {
    await _plugin.cancel(id);
  }
}
