// lib/main.dart — VERSIÓN FINAL
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/login_screen.dart';
import 'features/student/student_home_screen.dart';
import 'features/teacher/teacher_course_shell.dart';
import 'features/admin/admin_home_screen.dart';
import 'features/admin/admin_users_screen.dart';
import 'features/admin/admin_rewards_screen.dart';
import 'features/admin/admin_stats_screen.dart';
import 'features/admin/admin_settings_screen.dart';
import 'features/institution/institution_home_screen.dart';
import 'features/admin/admin_institutions_screen.dart';
import 'features/rewards/rewards_screen.dart';
import 'features/ranking/ranking_screen.dart';
import 'features/history/student_history_screen.dart';
import 'features/history/redemptions_history_screen.dart';
import 'features/student/student_profile_screen.dart';
import 'models/models.dart';
import 'screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    systemNavigationBarColor: Colors.white,
    systemNavigationBarIconBrightness: Brightness.dark,
  ));
  runApp(const ProviderScope(child: EcoCoinsApp()));
}

class EcoCoinsApp extends StatelessWidget {
  const EcoCoinsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'EcoCoins',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      initialRoute: '/',
      onGenerateRoute: _generateRoute,
    );
  }

  Route<dynamic>? _generateRoute(RouteSettings s) {
    switch (s.name) {
      case '/':
        return _fade(const SplashScreen(), s);
      case '/login':
        return _slide(const LoginScreen(), s);
      case '/student/home':
        return _fade(StudentHomeScreen(user: s.arguments as UserModel), s);
      case '/student/history':
        return _slide(StudentHistoryScreen(user: s.arguments as UserModel), s);
      case '/student/redemptions':
        return _slide(
            RedemptionsHistoryScreen(user: s.arguments as UserModel), s);
      case '/student/rewards':
        return _slide(RewardsScreen(user: s.arguments as UserModel), s);
      case '/student/ranking':
        return _slide(const RankingScreen(), s);
      case '/student/profile':
        return _slide(StudentProfileScreen(user: s.arguments as UserModel), s);
      case '/teacher/home':
        return _fade(TeacherCourseShell(teacher: s.arguments as UserModel), s);
      case '/admin/home':
        return _fade(AdminHomeScreen(admin: s.arguments as UserModel), s);
      case '/admin/users':
        return _slide(const AdminUsersScreen(), s);
      case '/institution/home':
        return _fade(InstitutionHomeScreen(user: s.arguments as UserModel), s);
      case '/admin/institutions':
        return _slide(const AdminInstitutionsScreen(), s);
      case '/admin/rewards':
        return _slide(const AdminRewardsScreen(), s);
      case '/admin/stats':
        return _slide(const AdminStatsScreen(), s);
      case '/admin/settings':
        return _slide(const AdminSettingsScreen(), s);
      default:
        return _fade(const LoginScreen(), s);
    }
  }

  PageRoute _fade(Widget page, RouteSettings s) => PageRouteBuilder(
        settings: s,
        pageBuilder: (_, __, ___) => page,
        transitionsBuilder: (_, a, __, child) =>
            FadeTransition(opacity: a, child: child),
        transitionDuration: const Duration(milliseconds: 320),
      );

  PageRoute _slide(Widget page, RouteSettings s) => PageRouteBuilder(
        settings: s,
        pageBuilder: (_, __, ___) => page,
        transitionsBuilder: (_, a, __, child) => SlideTransition(
          position: Tween<Offset>(begin: const Offset(1, 0), end: Offset.zero)
              .animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
          child: child,
        ),
        transitionDuration: const Duration(milliseconds: 360),
      );
}
