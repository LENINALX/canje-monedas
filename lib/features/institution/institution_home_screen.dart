import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../models/models.dart';
import '../../services/services.dart';

class InstitutionHomeScreen extends StatefulWidget {
  final UserModel user;
  const InstitutionHomeScreen({super.key, required this.user});
  @override
  State<InstitutionHomeScreen> createState() => _InstitutionHomeScreenState();
}

class _InstitutionHomeScreenState extends State<InstitutionHomeScreen> {
  final _service = BackendService();
  int _tab = 0;
  String _institutionId = '';
  bool _isResolvingInstitution = true;
  int _refreshVersion = 0;

  @override
  void initState() {
    super.initState();
    _institutionId = widget.user.institutionId?.trim() ?? '';
    _resolveInstitution();
  }

  Future<void> _resolveInstitution() async {
    if (_institutionId.isNotEmpty) {
      if (mounted) {
        setState(() => _isResolvingInstitution = false);
      }
      return;
    }

    try {
      final currentUser = await AuthService().getCurrentUser();
      final institutionId = currentUser?.institutionId?.trim() ?? '';
      if (mounted) {
        setState(() {
          _institutionId = institutionId;
          _isResolvingInstitution = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isResolvingInstitution = false);
      }
    }
  }

  Future<void> _logout() async {
    await AuthService().signOut();
    if (mounted) {
      Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
    }
  }

  Future<void> _newCourse() async {
    final name = TextEditingController();
    final parallel = TextEditingController();
    final save = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
              title: const Text('Nuevo curso'),
              content: Column(mainAxisSize: MainAxisSize.min, children: [
                TextField(
                    controller: name,
                    decoration:
                        const InputDecoration(labelText: 'Nombre del curso')),
                TextField(
                    controller: parallel,
                    decoration:
                        const InputDecoration(labelText: 'Paralelo (opcional)'))
              ]),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancelar')),
                FilledButton(
                    onPressed: () async {
                      if (name.text.trim().isEmpty) {
                        return;
                      }
                      try {
                        await _service.createCourse(CourseModel(
                            id: '',
                            name: name.text.trim(),
                            parallel: parallel.text.trim().isEmpty
                                ? null
                                : parallel.text.trim(),
                            institutionId: _institutionId,
                            createdAt: DateTime.now()));
                        if (context.mounted) Navigator.pop(context, true);
                      } catch (error) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                              content:
                                  Text('No se pudo crear el curso: $error')));
                        }
                      }
                    },
                    child: const Text('Crear'))
              ],
            ));
    if (save == true && mounted) {
      setState(() => _refreshVersion++);
    }
  }

  Future<void> _newTeacher() async {
    final name = TextEditingController();
    final email = TextEditingController();
    final password = TextEditingController();
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Nuevo docente'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
              controller: name,
              decoration: const InputDecoration(labelText: 'Nombre completo')),
          TextField(
              controller: email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Correo de acceso')),
          TextField(
              controller: password,
              obscureText: true,
              decoration:
                  const InputDecoration(labelText: 'Contraseña temporal')),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar')),
          FilledButton(
              onPressed: () async {
                if (name.text.trim().isEmpty ||
                    !email.text.contains('@') ||
                    password.text.length < 6) return;
                try {
                  await AuthService().createUser(
                    email: email.text.trim(),
                    password: password.text,
                    name: name.text.trim(),
                    role: AppConstants.roleTeacher,
                    institutionId: _institutionId,
                  );
                  if (context.mounted) Navigator.pop(context, true);
                } catch (error) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text('No se pudo crear el docente: $error')));
                  }
                }
              },
              child: const Text('Crear')),
        ],
      ),
    );
    if (saved == true && mounted) {
      setState(() => _refreshVersion++);
    }
  }

  Future<void> _assignTeacherToCourse() async {
    final courses = await _service
        .getCourses(institutionId: _institutionId, limit: 500)
        .first;
    if (!mounted) return;

    if (courses.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Primero crea un curso para poder asignar un docente.'),
      ));
      return;
    }

    String selectedCourseId = courses.first.id;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Asignar docente a un curso'),
          content: SizedBox(
            width: double.maxFinite,
            height: 420,
            child: Column(
              children: [
                DropdownButtonFormField<String>(
                  initialValue: selectedCourseId,
                  decoration: const InputDecoration(labelText: 'Curso'),
                  items: courses
                      .map((course) => DropdownMenuItem(
                            value: course.id,
                            child: Text(course.displayName),
                          ))
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() => selectedCourseId = value);
                    }
                  },
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: StreamBuilder<List<UserModel>>(
                    stream: _service.getUsersByInstitution(
                      _institutionId,
                      role: AppConstants.roleTeacher,
                      limit: 500,
                    ),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final teachers = snapshot.data!;
                      if (teachers.isEmpty) {
                        return const Center(
                          child: Text('No hay docentes para asignar.'),
                        );
                      }
                      return ListView.builder(
                        itemCount: teachers.length,
                        itemBuilder: (_, index) {
                          final teacher = teachers[index];
                          return ListTile(
                            leading:
                                CircleAvatar(child: Text(teacher.initials)),
                            title: Text(teacher.name),
                            subtitle: Text(teacher.email),
                            trailing: teacher.courseId == null
                                ? null
                                : const Icon(Icons.class_rounded),
                            onTap: () async {
                              try {
                                await _service.updateUser(teacher.id, {
                                  'institutionId': _institutionId,
                                  'grade': selectedCourseId,
                                });
                                if (!mounted || !dialogContext.mounted) return;
                                Navigator.pop(dialogContext);
                                setState(() => _refreshVersion++);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Docente asignado al curso.'),
                                  ),
                                );
                              } catch (error) {
                                if (dialogContext.mounted) {
                                  ScaffoldMessenger.of(dialogContext)
                                      .showSnackBar(SnackBar(
                                    content: Text('No se pudo asignar: $error'),
                                  ));
                                }
                              }
                            },
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancelar'),
            ),
          ],
        ),
      ),
    );
  }

  void _showCreateOptions() => showModalBottomSheet(
        context: context,
        builder: (context) => SafeArea(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
              leading: const Icon(Icons.class_rounded),
              title: const Text('Crear curso'),
              subtitle: const Text('Registra un curso para la institución'),
              onTap: () {
                Navigator.pop(context);
                _newCourse();
              }),
          ListTile(
              leading: const Icon(Icons.person_add_alt_1_rounded),
              title: const Text('Crear docente'),
              subtitle: const Text('Cuenta que podrá elegir y operar cursos'),
              onTap: () {
                Navigator.pop(context);
                _newTeacher();
              }),
        ])),
      );

  void _showTeacherOptions() => showModalBottomSheet(
        context: context,
        builder: (context) => SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(
              leading: const Icon(Icons.person_add_alt_1_rounded),
              title: const Text('Crear docente'),
              onTap: () {
                Navigator.pop(context);
                _newTeacher();
              },
            ),
            ListTile(
              leading: const Icon(Icons.assignment_ind_rounded),
              title: const Text('Asignar docente'),
              subtitle: const Text('Vincula un docente a un curso'),
              onTap: () {
                Navigator.pop(context);
                _assignTeacherToCourse();
              },
            ),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    if (_isResolvingInstitution) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_institutionId.isEmpty) {
      return Scaffold(
        backgroundColor: AppColors.backgroundGray,
        appBar: AppBar(title: const Text('Institución')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Esta cuenta no tiene una institución asignada. '
              'Solicita al administrador que la vincule a una institución.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    final pages = [
      KeyedSubtree(
          key: ValueKey('summary-$_refreshVersion'), child: _summary()),
      KeyedSubtree(
          key: ValueKey('courses-$_refreshVersion'), child: _courses()),
      KeyedSubtree(
          key: ValueKey('teachers-$_refreshVersion'), child: _teachers()),
      KeyedSubtree(
          key: ValueKey('records-$_refreshVersion'), child: _records()),
      KeyedSubtree(
          key: ValueKey('ranking-$_refreshVersion'), child: _ranking()),
    ];
    return Scaffold(
      backgroundColor: AppColors.backgroundGray,
      appBar: AppBar(
          title: Text('Institución',
              style: GoogleFonts.nunito(fontWeight: FontWeight.w800)),
          actions: [
            IconButton(
              tooltip: 'Cerrar sesión',
              onPressed: _logout,
              icon: const Icon(Icons.logout_rounded),
            ),
          ]),
      body: pages[_tab],
      floatingActionButton: _tab == 1 || _tab == 2
          ? FloatingActionButton.extended(
              onPressed: _tab == 1 ? _showCreateOptions : _showTeacherOptions,
              icon: const Icon(Icons.add),
              label: Text(_tab == 2 ? 'Gestionar' : 'Crear'))
          : null,
      bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (v) => setState(() => _tab = v),
          destinations: const [
            NavigationDestination(
                icon: Icon(Icons.dashboard_outlined),
                selectedIcon: Icon(Icons.dashboard),
                label: 'Resumen'),
            NavigationDestination(
                icon: Icon(Icons.class_outlined),
                selectedIcon: Icon(Icons.class_),
                label: 'Cursos'),
            NavigationDestination(
                icon: Icon(Icons.people_outline),
                selectedIcon: Icon(Icons.people),
                label: 'Profesores'),
            NavigationDestination(
                icon: Icon(Icons.history_outlined),
                selectedIcon: Icon(Icons.history),
                label: 'Registros'),
            NavigationDestination(
                icon: Icon(Icons.emoji_events_outlined),
                selectedIcon: Icon(Icons.emoji_events),
                label: 'Ranking')
          ]),
    );
  }

  Widget _summary() => FutureBuilder<Map<String, dynamic>>(
      future: _service.getInstitutionStats(_institutionId),
      builder: (_, snap) {
        if (snap.hasError) return _loadError(snap.error);
        if (!snap.hasData)
          return const Center(child: CircularProgressIndicator());
        final s = snap.data!;
        return ListView(padding: const EdgeInsets.all(20), children: [
          Text(widget.user.name,
              style: GoogleFonts.nunito(
                  fontSize: 24, fontWeight: FontWeight.w800)),
          const SizedBox(height: 18),
          _card('Cursos activos', '${s['totalCursos'] ?? 0}', '🏫'),
          _card('Kilogramos reciclados', '${s['totalKilos'] ?? 0} kg', '♻️'),
          _card(
              'EcoCoins generadas', '${s['totalPuntosGenerados'] ?? 0}', '🪙'),
          _card('Canjes realizados', '${s['totalCanjes'] ?? 0}', '🎁')
        ]);
      });

  Widget _card(String label, String value, String icon) => Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
          color: AppColors.white, borderRadius: BorderRadius.circular(16)),
      child: Row(children: [
        Text(icon, style: const TextStyle(fontSize: 26)),
        const SizedBox(width: 14),
        Expanded(child: Text(label)),
        Text(value,
            style:
                GoogleFonts.nunito(fontSize: 19, fontWeight: FontWeight.w800))
      ]));

  Future<bool> _confirmDeletion(String title, String message) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: AppColors.error),
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Eliminar'),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _editCourse(CourseModel course) async {
    final name = TextEditingController(text: course.name);
    final parallel = TextEditingController(text: course.parallel ?? '');
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Editar curso'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
            controller: name,
            decoration: const InputDecoration(labelText: 'Nombre del curso'),
          ),
          TextField(
            controller: parallel,
            decoration: const InputDecoration(labelText: 'Paralelo (opcional)'),
          ),
        ]),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () async {
              if (name.text.trim().isEmpty) return;
              try {
                await _service.updateCourse(course.id, {
                  'name': name.text.trim(),
                  'parallel': parallel.text.trim(),
                });
                if (context.mounted) Navigator.pop(context, true);
              } catch (error) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('No se pudo actualizar: $error')),
                  );
                }
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    if (saved == true && mounted) setState(() => _refreshVersion++);
  }

  Future<void> _deleteCourse(CourseModel course) async {
    if (!await _confirmDeletion(
      'Eliminar curso',
      'Se desactivará el curso "${course.displayName}".',
    )) return;
    try {
      await _service.deleteCourse(course.id);
      if (!mounted) return;
      setState(() => _refreshVersion++);
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Curso eliminado.')));
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('No se pudo eliminar: $error')));
      }
    }
  }

  Future<void> _editTeacher(UserModel teacher) async {
    final name = TextEditingController(text: teacher.name);
    final password = TextEditingController();
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Editar docente'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
            controller: name,
            decoration: const InputDecoration(labelText: 'Nombre completo'),
          ),
          TextField(
            controller: password,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'Nueva contraseña (opcional)',
            ),
          ),
        ]),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () async {
              if (name.text.trim().isEmpty) return;
              try {
                await _service.updateUser(teacher.id, {
                  'name': name.text.trim(),
                  if (password.text.isNotEmpty) 'password': password.text,
                });
                if (context.mounted) Navigator.pop(context, true);
              } catch (error) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('No se pudo actualizar: $error')),
                  );
                }
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    if (saved == true && mounted) setState(() => _refreshVersion++);
  }

  Future<void> _deleteTeacher(UserModel teacher) async {
    if (!await _confirmDeletion(
      'Eliminar docente',
      'Se desactivará la cuenta de ${teacher.name}.',
    )) return;
    try {
      await _service.deleteUser(teacher.id);
      if (!mounted) return;
      setState(() => _refreshVersion++);
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Docente eliminado.')));
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('No se pudo eliminar: $error')));
      }
    }
  }

  Widget _courses() => FutureBuilder<List<CourseModel>>(
      future: _service.getCourses(institutionId: _institutionId).first,
      builder: (_, snap) {
        if (snap.hasError) return _loadError(snap.error);
        if (!snap.hasData)
          return const Center(child: CircularProgressIndicator());
        if (snap.data!.isEmpty)
          return const Center(child: Text('No hay cursos registrados.'));
        return ListView(
            padding: const EdgeInsets.all(16),
            children: snap.data!
                .map((c) => Card(
                    child: ListTile(
                        leading: const CircleAvatar(child: Icon(Icons.class_)),
                        title: Text(c.displayName),
                        subtitle: Text('${c.points} EcoCoins'),
                        trailing: PopupMenuButton<String>(
                          onSelected: (action) => action == 'edit'
                              ? _editCourse(c)
                              : _deleteCourse(c),
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 'edit', child: Text('Editar')),
                            PopupMenuItem(
                                value: 'delete', child: Text('Eliminar')),
                          ],
                        ))))
                .toList());
      });

  Widget _teachers() => StreamBuilder<List<UserModel>>(
        stream: _service.getUsersByInstitution(
          _institutionId,
          role: AppConstants.roleTeacher,
          limit: 500,
        ),
        builder: (_, snap) {
          if (snap.hasError) return _loadError(snap.error);
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final teachers = snap.data!;
          if (teachers.isEmpty) {
            return const Center(child: Text('No hay profesores registrados.'));
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: teachers
                .map((teacher) => Card(
                      child: ListTile(
                        leading: CircleAvatar(child: Text(teacher.initials)),
                        title: Text(teacher.name),
                        subtitle: Text(teacher.email),
                        trailing: PopupMenuButton<String>(
                          onSelected: (action) => action == 'edit'
                              ? _editTeacher(teacher)
                              : _deleteTeacher(teacher),
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 'edit', child: Text('Editar')),
                            PopupMenuItem(
                                value: 'delete', child: Text('Eliminar')),
                          ],
                        ),
                      ),
                    ))
                .toList(),
          );
        },
      );

  Widget _records() => StreamBuilder<List<DeliveryModel>>(
      stream: _service.getInstitutionDeliveries(_institutionId),
      builder: (_, snap) {
        if (snap.hasError) return _loadError(snap.error);
        if (!snap.hasData)
          return const Center(child: CircularProgressIndicator());
        if (snap.data!.isEmpty)
          return const Center(child: Text('No hay registros de reciclaje.'));
        return ListView(
            padding: const EdgeInsets.all(16),
            children: snap.data!
                .map((d) => Card(
                    child: ListTile(
                        leading: const Icon(Icons.recycling),
                        title: Text('${d.studentName}: ${d.quantity} kg'),
                        subtitle: Text(
                            '${d.timestamp.day}/${d.timestamp.month}/${d.timestamp.year}'),
                        trailing: Text('+${d.coinsEarned} 🪙'))))
                .toList());
      });

  Widget _ranking() => FutureBuilder<List<CourseModel>>(
      future: _service.getInstitutionCourseRanking(_institutionId),
      builder: (_, snap) {
        if (snap.hasError) return _loadError(snap.error);
        if (!snap.hasData)
          return const Center(child: CircularProgressIndicator());
        return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: snap.data!.length,
            itemBuilder: (_, i) {
              final c = snap.data![i];
              return Card(
                  child: ListTile(
                      leading: CircleAvatar(child: Text('${i + 1}')),
                      title: Text(c.displayName),
                      trailing: Text('${c.points} 🪙')));
            });
      });

  Widget _loadError(Object? error) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, color: AppColors.error, size: 42),
              const SizedBox(height: 12),
              const Text(
                'No se pudieron cargar los datos de la institución.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                error?.toString() ?? 'Error desconocido.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => setState(() {}),
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
}
