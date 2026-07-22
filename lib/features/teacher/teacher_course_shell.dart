import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/constants/app_colors.dart';
import '../../models/models.dart';
import '../../services/services.dart';
import '../history/student_history_screen.dart';
import '../ranking/ranking_screen.dart';
import '../rewards/rewards_screen.dart';

/// Área docente basada en las vistas de curso ya usadas por el estudiante.
/// El docente elige el curso sobre el que registra reciclajes y canjes.
class TeacherCourseShell extends StatefulWidget {
  final UserModel teacher;
  const TeacherCourseShell({super.key, required this.teacher});

  @override
  State<TeacherCourseShell> createState() => _TeacherCourseShellState();
}

class _TeacherCourseShellState extends State<TeacherCourseShell> {
  final _backend = BackendService();
  int _tab = 0;
  String? _courseId;
  List<CourseModel> _courses = const [];
  bool _loadingCourses = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadCourses();
  }

  Future<void> _loadCourses() async {
    setState(() {
      _loadingCourses = true;
      _loadError = null;
    });
    try {
      // El docente solo opera el curso asignado por Administración.
      final assignedCourseId = widget.teacher.courseId?.trim() ?? '';
      final courses = assignedCourseId.isEmpty
          ? <CourseModel>[]
          : <CourseModel>[await _backend.getCourse(assignedCourseId)];
      if (!mounted) return;
      setState(() {
        _courses = courses;
        _courseId = courses.any((item) => item.id == _courseId)
            ? _courseId
            : (courses.isEmpty ? null : courses.first.id);
        _loadingCourses = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadingCourses = false;
        _loadError = error.toString();
      });
    }
  }

  CourseModel? get _selectedCourse {
    for (final course in _courses) {
      if (course.id == _courseId) return course;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundGray,
      appBar: AppBar(
        title: Text('Panel docente',
            style: GoogleFonts.nunito(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            tooltip: 'Cerrar sesión',
            onPressed: _logout,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: _loadingCourses
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
              ? _errorView()
              : _courses.isEmpty
                  ? _emptyCoursesView()
                  : Column(
                      children: [
                        _courseSelector(),
                        Expanded(child: _pageForTab()),
                      ],
                    ),
      bottomNavigationBar: _bottomNav(),
    );
  }

  Widget _courseSelector() => Container(
        margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: _courseId,
            isExpanded: true,
            icon: const Icon(Icons.keyboard_arrow_down_rounded),
            items: _courses
                .map((course) => DropdownMenuItem(
                      value: course.id,
                      child: Text('Curso: ${course.displayName}'),
                    ))
                .toList(),
            onChanged: (value) => setState(() => _courseId = value),
          ),
        ),
      );

  Widget _pageForTab() {
    final course = _selectedCourse!;
    switch (_tab) {
      case 0:
        return TeacherRecyclingRegister(
            key: ValueKey('register-${course.id}'),
            course: course,
            onRegistered: _loadCourses);
      case 1:
        return StudentHistoryScreen(
            key: ValueKey('history-${course.id}'),
            user: widget.teacher,
            courseId: course.id);
      case 2:
        return RankingScreen(
            user: widget.teacher, institutionId: widget.teacher.institutionId);
      case 3:
        return RewardsScreen(
            key: ValueKey('rewards-${course.id}'),
            user: widget.teacher,
            courseId: course.id);
      default:
        return _redemptionsPage(course);
    }
  }

  Widget _redemptionsPage(CourseModel course) =>
      StreamBuilder<List<RedemptionModel>>(
        stream: _backend.getCourseRedemptions(course.id),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final redemptions = snapshot.data!;
          if (redemptions.isEmpty) {
            return const Center(child: Text('No has realizado canjes aún.'));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: redemptions.length,
            itemBuilder: (_, index) {
              final redemption = redemptions[index];
              final (label, color, icon) = switch (redemption.status) {
                'approved' => (
                    'Aceptado',
                    AppColors.primaryGreen,
                    Icons.check_circle
                  ),
                'rejected' => ('Rechazado', AppColors.error, Icons.cancel),
                _ => ('Pendiente', AppColors.warning, Icons.schedule),
              };
              return Card(
                child: ListTile(
                  leading: const CircleAvatar(
                    child: Icon(Icons.card_giftcard_rounded),
                  ),
                  title: Text(redemption.rewardName),
                  subtitle: Text(
                    '${redemption.timestamp.day}/${redemption.timestamp.month}/${redemption.timestamp.year} · ${redemption.coinsSpent} EcoCoins',
                  ),
                  trailing: Chip(
                    avatar: Icon(icon, size: 18, color: color),
                    label: Text(label),
                    labelStyle:
                        TextStyle(color: color, fontWeight: FontWeight.w700),
                    backgroundColor: color.withValues(alpha: 0.1),
                    side: BorderSide.none,
                  ),
                ),
              );
            },
          );
        },
      );

  Widget _bottomNav() => NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (value) => setState(() => _tab = value),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.recycling_outlined),
              selectedIcon: Icon(Icons.recycling),
              label: 'Registrar'),
          NavigationDestination(
              icon: Icon(Icons.history_outlined),
              selectedIcon: Icon(Icons.history),
              label: 'Historial'),
          NavigationDestination(
              icon: Icon(Icons.emoji_events_outlined),
              selectedIcon: Icon(Icons.emoji_events),
              label: 'Ranking'),
          NavigationDestination(
              icon: Icon(Icons.card_giftcard_outlined),
              selectedIcon: Icon(Icons.card_giftcard),
              label: 'Premios'),
          NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long),
              label: 'Canjes'),
        ],
      );

  Widget _errorView() => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.error_outline, size: 48, color: AppColors.error),
            const SizedBox(height: 12),
            Text('No se pudieron cargar los cursos',
                style: GoogleFonts.nunito(fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(_loadError!, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(
                onPressed: _loadCourses, child: const Text('Reintentar')),
          ]),
        ),
      );

  Widget _emptyCoursesView() => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
              'No tienes un curso asignado. Solicita al administrador que te vincule a un curso.',
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(fontSize: 16)),
        ),
      );

  Future<void> _logout() async {
    await AuthService().signOut();
    if (mounted) {
      Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
    }
  }
}

class TeacherRecyclingRegister extends StatefulWidget {
  final CourseModel course;
  final Future<void> Function() onRegistered;
  const TeacherRecyclingRegister(
      {super.key, required this.course, required this.onRegistered});

  @override
  State<TeacherRecyclingRegister> createState() =>
      _TeacherRecyclingRegisterState();
}

class _TeacherRecyclingRegisterState extends State<TeacherRecyclingRegister> {
  final _formKey = GlobalKey<FormState>();
  final _kilosController = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _kilosController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Registrar reciclaje',
                        style: GoogleFonts.nunito(
                            fontSize: 23, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    Text('Curso: ${widget.course.displayName}'),
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: _kilosController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                          labelText: 'Kilogramos reciclados',
                          suffixText: 'kg',
                          border: OutlineInputBorder()),
                      validator: (value) {
                        final kilos = int.tryParse(value?.trim() ?? '');
                        return kilos == null || kilos < 1
                            ? 'Ingresa un número entero mayor a cero.'
                            : null;
                      },
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _saving ? null : _save,
                        icon: _saving
                            ? const SizedBox.square(
                                dimension: 18,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.save_outlined),
                        label: Text(
                            _saving ? 'Registrando...' : 'Registrar reciclaje'),
                      ),
                    ),
                  ]),
            ),
          ),
        ),
      );

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await BackendService().registerCourseRecycling(
          courseId: widget.course.id,
          kilos: int.parse(_kilosController.text.trim()));
      await widget.onRegistered();
      if (!mounted) return;
      _kilosController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Reciclaje registrado correctamente.')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo registrar: $error')));
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }
}
