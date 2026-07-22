// lib/core/constants/app_constants.dart

class AppConstants {
  // App Info
  static const String appName = 'EcoCoins';
  static const String appVersion = '1.0.0';

  // Catálogo heredado para las pantallas antiguas de profesor. El flujo actual
  // usa kilogramos y no muestra estas opciones.
  static const Map<String, Map<String, dynamic>> bottleSizes = {
    '250ml': {'label': '250 ml', 'coins': 1, 'icon': '🧴'},
    '500ml': {'label': '500 ml', 'coins': 2, 'icon': '🍶'},
    '1L': {'label': '1 Litro', 'coins': 4, 'icon': '🍾'},
    '2L': {'label': '2 Litros', 'coins': 8, 'icon': '🫙'},
  };

  // User Roles
  static const String roleSuperAdmin = 'superadmin';
  static const String roleInstitution = 'institution';

  // El backend desplegado usa DOCENTE para operar los cursos de su institución.
  static const String roleTeacher = 'teacher';
  // Rol heredado: se conserva para compatibilidad, pero no forma parte del flujo.
  static const String roleStudent = 'student';
  static const String roleAdmin = roleSuperAdmin;

  // Legacy collection names kept for compatibility with older screens.
  static const String usersCollection = 'users';
  static const String deliveriesCollection = 'deliveries';
  static const String rewardsCollection = 'rewards';
  static const String redemptionsCollection = 'redemptions';
  static const String statsCollection = 'stats';
  static const String institutionsCollection = 'institutions';

  // Shared Prefs Keys
  static const String keyRememberMe = 'remember_me';
  static const String keySavedEmail = 'saved_email';
  static const String keyUserRole = 'user_role';
}

// lib/routes/app_routes.dart
class AppRoutes {
  static const String splash = '/';
  static const String login = '/login';

  // Student
  static const String studentHome = '/student/home';
  static const String studentHistory = '/student/history';
  static const String studentRanking = '/student/ranking';
  static const String studentRewards = '/student/rewards';
  static const String studentProfile = '/student/profile';

  // Teacher
  static const String teacherHome = '/teacher/home';
  static const String teacherRegister = '/teacher/register';
  static const String teacherHistory = '/teacher/history';
  static const String teacherSearch = '/teacher/search';

  // Admin
  static const String adminHome = '/admin/home';
  static const String adminUsers = '/admin/users';
  static const String adminInstitutions = '/admin/institutions';
  static const String adminRewards = '/admin/rewards';
  static const String adminStats = '/admin/stats';
  static const String adminRanking = '/admin/ranking';
  static const String adminSettings = '/admin/settings';
}
