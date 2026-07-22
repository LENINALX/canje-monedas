import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../models/models.dart';
import '../../services/services.dart';
import '../../widgets/widgets.dart';

class AdminInstitutionsScreen extends StatefulWidget {
  const AdminInstitutionsScreen({super.key});

  @override
  State<AdminInstitutionsScreen> createState() =>
      _AdminInstitutionsScreenState();
}

class _AdminInstitutionsScreenState extends State<AdminInstitutionsScreen> {
  final _backendService = BackendService();
  final _authService = AuthService();
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;
  String _searchQuery = '';
  String _stateFilter = 'TODOS';
  late Future<List<InstitutionModel>> _institutionsFuture;

  @override
  void initState() {
    super.initState();
    _institutionsFuture = _loadInstitutions();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<List<InstitutionModel>> _loadInstitutions() async {
    return _backendService
        .getInstitutions(
          search: _searchQuery,
          estado: _stateFilter == 'TODOS' ? null : _stateFilter,
          limit: 50,
        )
        .first;
  }

  void _refreshInstitutions() {
    if (!mounted) return;
    setState(() {
      _institutionsFuture = _loadInstitutions();
    });
  }

  void _onSearchChanged(String value) {
    if (_debounce?.isActive ?? false) {
      _debounce!.cancel();
    }
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      setState(() {
        _searchQuery = value.trim();
        _institutionsFuture = _loadInstitutions();
      });
    });
  }

  void _onStateChanged(String? value) {
    if (value == null) return;
    setState(() {
      _stateFilter = value;
      _institutionsFuture = _loadInstitutions();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundGray,
      appBar: AppBar(
        title: Text(
          'Instituciones',
          style: GoogleFonts.nunito(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.add_rounded,
              color: AppColors.primaryGreen,
            ),
            onPressed: _showCreateInstitutionDialog,
            tooltip: 'Crear institución',
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: _onSearchChanged,
                  decoration: InputDecoration(
                    hintText: 'Buscar institución...',
                    prefixIcon: const Icon(Icons.search_rounded,
                        color: AppColors.lightText),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close,
                                color: AppColors.lightText),
                            onPressed: () {
                              _searchController.clear();
                              _onSearchChanged('');
                            },
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: DropdownButton<String>(
                    value: _stateFilter,
                    underline: const SizedBox(),
                    items: const [
                      DropdownMenuItem(value: 'TODOS', child: Text('Todos')),
                      DropdownMenuItem(value: 'ACTIVO', child: Text('Activos')),
                      DropdownMenuItem(
                          value: 'INACTIVO', child: Text('Inactivos')),
                    ],
                    onChanged: _onStateChanged,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<InstitutionModel>>(
              future: _institutionsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LoadingWidget(
                      message: 'Cargando instituciones...');
                }

                if (snapshot.hasError) {
                  return EmptyStateWidget(
                    emoji: '⚠️',
                    title: 'No se pudieron cargar las instituciones',
                    subtitle: snapshot.error.toString(),
                    onAction: _refreshInstitutions,
                    actionLabel: 'Reintentar',
                  );
                }

                final institutions = snapshot.data ?? [];
                if (institutions.isEmpty) {
                  return EmptyStateWidget(
                    emoji: '🏫',
                    title: 'No hay instituciones',
                    subtitle:
                        'Crea una institución para asignar profesores y estudiantes.',
                    onAction: _showCreateInstitutionDialog,
                    actionLabel: 'Crear institución',
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                  itemCount: institutions.length,
                  itemBuilder: (context, index) {
                    final institution = institutions[index];
                    return _buildInstitutionCard(institution);
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primaryGreen,
        icon: const Icon(Icons.add_rounded),
        label: Text(
          'Nueva',
          style: GoogleFonts.nunito(fontWeight: FontWeight.w800),
        ),
        onPressed: _showCreateInstitutionDialog,
      ),
    );
  }

  Widget _buildInstitutionCard(InstitutionModel institution) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        title: Text(
          institution.name,
          style: GoogleFonts.nunito(
            fontWeight: FontWeight.w800,
            fontSize: 16,
            color: AppColors.darkText,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              institution.description ?? 'Sin descripción',
              style: GoogleFonts.nunito(
                fontSize: 13,
                color: AppColors.mediumText,
              ),
            ),
            if (institution.email != null &&
                institution.email!.trim().isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                institution.email!,
                style: GoogleFonts.nunito(
                  fontSize: 12,
                  color: AppColors.lightText,
                ),
              ),
            ],
          ],
        ),
        trailing: IconButton(
          icon: const Icon(Icons.arrow_forward_ios_rounded,
              color: AppColors.lightText),
          onPressed: () async {
            final changed = await Navigator.push<bool>(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    InstitutionDetailScreen(institution: institution),
              ),
            );
            if (changed == true && mounted) setState(() {});
          },
        ),
      ),
    );
  }

  void _showCreateInstitutionDialog() {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passwordCtrl = TextEditingController();
    final descriptionCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool isLoading = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Text(
            'Nueva institución',
            style: GoogleFonts.nunito(fontWeight: FontWeight.w700),
          ),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _dialogField(
                    nameCtrl,
                    'Nombre de la institución',
                    Icons.school_rounded,
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Campo requerido'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  _dialogField(
                    emailCtrl,
                    'Correo de acceso',
                    Icons.email_outlined,
                    keyboardType: TextInputType.emailAddress,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Campo requerido';
                      }
                      return value.contains('@') ? null : 'Correo inválido';
                    },
                  ),
                  const SizedBox(height: 12),
                  _dialogField(
                    passwordCtrl,
                    'Contraseña',
                    Icons.lock_outline,
                    obscure: true,
                    validator: (value) => value == null || value.length < 8
                        ? 'Mínimo 8 caracteres'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  _dialogField(descriptionCtrl, 'Descripción opcional',
                      Icons.description_outlined),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Cancelar',
                  style: GoogleFonts.nunito(color: AppColors.mediumText)),
            ),
            ElevatedButton(
              onPressed: isLoading
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDialogState(() => isLoading = true);

                      try {
                        final createdInstitution =
                            await _backendService.createInstitution(
                          InstitutionModel(
                            id: '',
                            name: nameCtrl.text.trim(),
                            description: descriptionCtrl.text.trim().isEmpty
                                ? null
                                : descriptionCtrl.text.trim(),
                            email: emailCtrl.text.trim(),
                            createdAt: DateTime.now(),
                          ),
                        );

                        if (createdInstitution.id.isEmpty) {
                          throw Exception(
                            'No se pudo obtener el ID de la institución creada.',
                          );
                        }

                        await _authService.createUser(
                          email: emailCtrl.text.trim(),
                          password: passwordCtrl.text,
                          nombres: 'N/A',
                          apellidos: 'N/A',
                          cedula: 'N/A-${createdInstitution.id}',
                          telefono: 'N/A',
                          role: AppConstants.roleInstitution,
                          institutionId: createdInstitution.id,
                          institutionName: nameCtrl.text.trim(),
                        );

                        if (!context.mounted) return;
                        Navigator.pop(context);
                        _refreshInstitutions();
                        _showSnack('Institución y credenciales creadas');
                      } catch (e) {
                        if (!context.mounted) return;
                        _showSnack('Error: $e', isError: true);
                      } finally {
                        if (context.mounted) {
                          setDialogState(() => isLoading = false);
                        }
                      }
                    },
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryGreen),
              child: isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2),
                    )
                  : Text('Crear',
                      style: GoogleFonts.nunito(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dialogField(
    TextEditingController ctrl,
    String hint,
    IconData icon, {
    bool obscure = false,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: ctrl,
      obscureText: obscure,
      keyboardType: keyboardType,
      validator: validator,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: Icon(icon, color: AppColors.lightText, size: 20),
        filled: true,
        fillColor: AppColors.backgroundGray,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primaryGreen, width: 2),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message,
            style: GoogleFonts.nunito(fontWeight: FontWeight.w600)),
        backgroundColor: isError ? AppColors.error : AppColors.primaryGreen,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}

class InstitutionDetailScreen extends StatefulWidget {
  final InstitutionModel institution;

  const InstitutionDetailScreen({super.key, required this.institution});

  @override
  State<InstitutionDetailScreen> createState() =>
      _InstitutionDetailScreenState();
}

class _InstitutionDetailScreenState extends State<InstitutionDetailScreen> {
  final _backendService = BackendService();
  late InstitutionModel _institution;
  bool _isDownloadingReport = false;
  final TextEditingController _courseSearchController = TextEditingController();
  final Map<String, TextEditingController> _userSearchControllers = {};
  final Map<String, String> _userSearchQueries = {};
  final Map<String, String> _userStateFilters = {};
  final Map<String, Timer?> _userDebounces = {};
  String _courseSearchQuery = '';
  String _courseStateFilter = 'TODOS';
  int _coursesRefreshKey = 0;
  Timer? _courseDebounce;

  @override
  void initState() {
    super.initState();
    _institution = widget.institution;
  }

  @override
  void dispose() {
    _courseDebounce?.cancel();
    _courseSearchController.dispose();
    for (final controller in _userSearchControllers.values) {
      controller.dispose();
    }
    for (final debounce in _userDebounces.values) {
      debounce?.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundGray,
      appBar: AppBar(
        title: Text(
          _institution.name,
          style: GoogleFonts.nunito(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: 'Editar institución',
            icon: const Icon(Icons.edit_outlined, color: AppColors.info),
            onPressed: _showEditInstitutionDialog,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Descripción',
                      style: GoogleFonts.nunito(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Text(
                    _institution.description ?? 'No hay descripción.',
                    style: GoogleFonts.nunito(color: AppColors.mediumText),
                  ),
                  if (_institution.email != null &&
                      _institution.email!.trim().isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Text('Correo de acceso',
                        style: GoogleFonts.nunito(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    Text(
                      _institution.email!,
                      style: GoogleFonts.nunito(color: AppColors.mediumText),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          icon: const Icon(Icons.class_rounded),
                          label: Text('Crear curso',
                              style: GoogleFonts.nunito(
                                  fontWeight: FontWeight.w700)),
                          style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.warning),
                          onPressed: () => _showCreateCourseDialog(context),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          icon: _isDownloadingReport
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    color: AppColors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.download_rounded),
                          label: Text(
                            _isDownloadingReport
                                ? 'Descargando...'
                                : 'Descargar informe',
                            style: GoogleFonts.nunito(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.accentPurple,
                          ),
                          onPressed: _isDownloadingReport
                              ? null
                              : _downloadInstitutionReport,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          icon: const Icon(Icons.person_add_rounded),
                          label: Text('Asignar profesor',
                              style: GoogleFonts.nunito(
                                  fontWeight: FontWeight.w700)),
                          style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryGreen),
                          onPressed: () =>
                              _showAssignTeacherToCourseDialog(context),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Text('Cursos creados',
                style: GoogleFonts.nunito(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            _buildCoursesList(context),
            const SizedBox(height: 20),
            Text('Profesores asignados',
                style: GoogleFonts.nunito(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            _buildAssignedUsers(context, AppConstants.roleTeacher),
            const SizedBox(height: 20),
            Text('Recompensas disponibles',
                style: GoogleFonts.nunito(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            _buildRewardsList(),
          ],
        ),
      ),
    );
  }

  void _onCourseSearchChanged(String value) {
    if (_courseDebounce?.isActive ?? false) {
      _courseDebounce!.cancel();
    }
    _courseDebounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      setState(() => _courseSearchQuery = value.trim());
    });
  }

  void _onUserSearchChanged(String role, String value) {
    final debounce = _userDebounces[role];
    if (debounce?.isActive ?? false) {
      debounce!.cancel();
    }
    _userDebounces[role] = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      setState(() => _userSearchQueries[role] = value.trim());
    });
  }

  TextEditingController _userSearchControllerFor(String role) {
    return _userSearchControllers.putIfAbsent(
        role, () => TextEditingController());
  }

  String _userSearchQueryFor(String role) {
    return _userSearchQueries[role] ?? '';
  }

  String _userStateFilterFor(String role) {
    return _userStateFilters[role] ?? 'TODOS';
  }

  Widget _buildAssignedUsers(BuildContext context, String role) {
    final userSearchController = _userSearchControllerFor(role);
    final userSearchQuery = _userSearchQueryFor(role);
    final userStateFilter = _userStateFilterFor(role);

    return Column(
      children: [
        TextField(
          controller: userSearchController,
          onChanged: (value) => _onUserSearchChanged(role, value),
          decoration: InputDecoration(
            hintText: role == AppConstants.roleTeacher
                ? 'Buscar profesor...'
                : 'Buscar estudiante...',
            prefixIcon:
                const Icon(Icons.search_rounded, color: AppColors.lightText),
            suffixIcon: userSearchQuery.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.close, color: AppColors.lightText),
                    onPressed: () {
                      userSearchController.clear();
                      _onUserSearchChanged(role, '');
                    },
                  ),
          ),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: DropdownButton<String>(
            value: userStateFilter,
            underline: const SizedBox(),
            items: const [
              DropdownMenuItem(value: 'TODOS', child: Text('Todos')),
              DropdownMenuItem(value: 'ACTIVO', child: Text('Activos')),
              DropdownMenuItem(value: 'INACTIVO', child: Text('Inactivos')),
            ],
            onChanged: (value) {
              if (value == null) return;
              setState(() => _userStateFilters[role] = value);
            },
          ),
        ),
        const SizedBox(height: 8),
        StreamBuilder<List<UserModel>>(
          stream: _backendService.getUsersByInstitution(
            _institution.id,
            search: userSearchQuery,
            role: role,
            estado: userStateFilter == 'TODOS' ? null : userStateFilter,
            limit: 500,
          ),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const LoadingWidget(message: 'Cargando usuarios...');
            }

            final institutionId = _institution.id.trim();
            final users = (snapshot.data ?? []).where((u) {
              final userInstitutionId = (u.institutionId ?? '').trim();
              return u.role == role && userInstitutionId == institutionId;
            }).toList();

            if (users.isEmpty) {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(
                  role == AppConstants.roleTeacher
                      ? 'No hay profesores asignados a esta institución.'
                      : 'No hay estudiantes asignados a esta institución.',
                  style: GoogleFonts.nunito(color: AppColors.mediumText),
                ),
              );
            }

            return Column(
              children: users.map((user) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppColors.primaryGreen,
                      child: Text(user.initials,
                          style: GoogleFonts.nunito(color: AppColors.white)),
                    ),
                    title: Text(user.name,
                        style: GoogleFonts.nunito(fontWeight: FontWeight.w700)),
                    subtitle: Text(user.email,
                        style: GoogleFonts.nunito(color: AppColors.lightText)),
                    trailing: IconButton(
                      icon: const Icon(Icons.clear_rounded,
                          color: AppColors.error),
                      onPressed: () async {
                        await _backendService.updateUser(user.id, {
                          'institutionId': null,
                          if (user.isStudent) 'grade': null,
                          'institutionName': null,
                        });
                        await Future.delayed(const Duration(milliseconds: 300));
                        if (mounted) setState(() {});
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                  'Usuario desvinculado de la institución',
                                  style: GoogleFonts.nunito(
                                      fontWeight: FontWeight.w600)),
                              backgroundColor: AppColors.primaryGreen,
                              behavior: SnackBarBehavior.floating,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14)),
                            ),
                          );
                        }
                      },
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }

  Widget _buildCoursesList(BuildContext context) {
    return Column(
      children: [
        TextField(
          controller: _courseSearchController,
          onChanged: _onCourseSearchChanged,
          decoration: InputDecoration(
            hintText: 'Buscar curso...',
            prefixIcon:
                const Icon(Icons.search_rounded, color: AppColors.lightText),
            suffixIcon: _courseSearchQuery.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.close, color: AppColors.lightText),
                    onPressed: () {
                      _courseSearchController.clear();
                      _onCourseSearchChanged('');
                    },
                  ),
          ),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: DropdownButton<String>(
            value: _courseStateFilter,
            underline: const SizedBox(),
            items: const [
              DropdownMenuItem(value: 'TODOS', child: Text('Todos')),
              DropdownMenuItem(value: 'ACTIVO', child: Text('Activos')),
              DropdownMenuItem(value: 'INACTIVO', child: Text('Inactivos')),
            ],
            onChanged: (value) {
              if (value == null) return;
              setState(() => _courseStateFilter = value);
            },
          ),
        ),
        const SizedBox(height: 8),
        StreamBuilder<List<CourseModel>>(
          key: ValueKey(_coursesRefreshKey),
          stream: _backendService.getCourses(
            institutionId: _institution.id,
            search: _courseSearchQuery,
            estado: _courseStateFilter == 'TODOS' ? null : _courseStateFilter,
          ),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const LoadingWidget(message: 'Cargando cursos...');
            }

            if (snapshot.hasError) {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(
                  'No se pudieron cargar los cursos: ${snapshot.error}',
                  style: GoogleFonts.nunito(color: AppColors.error),
                ),
              );
            }

            final courses = snapshot.data ?? [];
            if (courses.isEmpty) {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(
                  'Aún no hay cursos creados para esta institución.',
                  style: GoogleFonts.nunito(color: AppColors.mediumText),
                ),
              );
            }

            return Column(
              children: courses.map((course) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: AppColors.warning,
                      child: Icon(Icons.class_rounded, color: AppColors.white),
                    ),
                    title: Text(course.displayName,
                        style: GoogleFonts.nunito(fontWeight: FontWeight.w700)),
                    subtitle: Text(
                      course.description?.trim().isNotEmpty == true
                          ? course.description!
                          : 'Sin descripción',
                      style: GoogleFonts.nunito(color: AppColors.lightText),
                    ),
                    trailing: IconButton(
                      tooltip: 'Eliminar curso',
                      icon: const Icon(Icons.delete_outline,
                          color: AppColors.error),
                      onPressed: () async {
                        final messenger = ScaffoldMessenger.of(context);
                        await _backendService.deleteCourse(course.id);
                        if (!mounted) return;
                        setState(() {});
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              'Curso eliminado',
                              style: GoogleFonts.nunito(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            backgroundColor: AppColors.primaryGreen,
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }

  Widget _buildRewardsList() {
    return StreamBuilder<List<RewardModel>>(
      stream: _backendService.getAllRewards(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingWidget(message: 'Cargando recompensas...');
        }

        final rewards = snapshot.data ?? [];
        if (rewards.isEmpty) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Text(
              'Aún no hay recompensas disponibles.',
              style: GoogleFonts.nunito(color: AppColors.mediumText),
            ),
          );
        }

        return Column(
          children: rewards.map((reward) {
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: ListTile(
                title: Text(reward.name,
                    style: GoogleFonts.nunito(fontWeight: FontWeight.w700)),
                subtitle: Text(reward.description,
                    style: GoogleFonts.nunito(color: AppColors.lightText)),
                trailing: Text('${reward.coinsCost} 💰',
                    style: GoogleFonts.nunito(fontWeight: FontWeight.w700)),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  void _showEditInstitutionDialog() {
    final nameCtrl = TextEditingController(text: _institution.name);
    final descriptionCtrl =
        TextEditingController(text: _institution.description ?? '');
    final formKey = GlobalKey<FormState>();
    bool isLoading = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Text(
            'Editar institución',
            style: GoogleFonts.nunito(fontWeight: FontWeight.w700),
          ),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _dialogField(
                  nameCtrl,
                  'Nombre de la institución',
                  Icons.school_rounded,
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Campo requerido'
                      : null,
                ),
                const SizedBox(height: 12),
                _dialogField(
                  descriptionCtrl,
                  'Descripción',
                  Icons.description_outlined,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isLoading ? null : () => Navigator.pop(ctx),
              child: Text(
                'Cancelar',
                style: GoogleFonts.nunito(color: AppColors.mediumText),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryGreen,
              ),
              onPressed: isLoading
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDialogState(() => isLoading = true);
                      final navigator = Navigator.of(ctx);
                      final messenger = ScaffoldMessenger.of(context);

                      try {
                        await _backendService.updateInstitution(
                          _institution.id,
                          {
                            'name': nameCtrl.text.trim(),
                            'description': descriptionCtrl.text.trim(),
                          },
                        );

                        if (!mounted) return;
                        setState(() {
                          _institution = InstitutionModel(
                            id: _institution.id,
                            name: nameCtrl.text.trim(),
                            description: descriptionCtrl.text.trim().isEmpty
                                ? null
                                : descriptionCtrl.text.trim(),
                            email: _institution.email,
                            userId: _institution.userId,
                            createdAt: _institution.createdAt,
                          );
                        });
                        navigator.pop();
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              'Institución actualizada',
                              style: GoogleFonts.nunito(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            backgroundColor: AppColors.primaryGreen,
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        );
                      } catch (e) {
                        if (!mounted) return;
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              'Error: $e',
                              style: GoogleFonts.nunito(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            backgroundColor: AppColors.error,
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        );
                      } finally {
                        if (mounted) {
                          setDialogState(() => isLoading = false);
                        }
                      }
                    },
              child: isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : Text(
                      'Guardar',
                      style: GoogleFonts.nunito(fontWeight: FontWeight.w700),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAssignTeacherToCourseDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => FutureBuilder<List<CourseModel>>(
        future: _backendService
            .getCourses(institutionId: _institution.id, limit: 500)
            .first,
        builder: (context, courseSnapshot) {
          if (courseSnapshot.connectionState == ConnectionState.waiting) {
            return const AlertDialog(
                content: LoadingWidget(message: 'Cargando cursos...'));
          }
          final courses = courseSnapshot.data ?? const <CourseModel>[];
          if (courses.isEmpty) {
            return AlertDialog(
              title: const Text('Sin cursos'),
              content: const Text(
                  'Primero crea un curso para poder asignarle un profesor.'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: const Text('Cerrar'))
              ],
            );
          }
          var selectedCourseId = courses.first.id;
          return StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24)),
                title: Text('Asignar profesor a un curso',
                    style: GoogleFonts.nunito(fontWeight: FontWeight.w700)),
                content: SizedBox(
                  width: double.maxFinite,
                  height: 460,
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    DropdownButtonFormField<String>(
                      value: selectedCourseId,
                      decoration: const InputDecoration(labelText: 'Curso'),
                      items: courses
                          .map((course) => DropdownMenuItem(
                              value: course.id,
                              child: Text(course.displayName)))
                          .toList(),
                      onChanged: (value) {
                        if (value != null)
                          setDialogState(() => selectedCourseId = value);
                      },
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: StreamBuilder<List<UserModel>>(
                        stream: _backendService.getAllUsers(
                          role: AppConstants.roleTeacher,
                          limit: 500,
                        ),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting)
                            return const LoadingWidget(
                                message: 'Cargando profesores...');
                          final teachers =
                              (snapshot.data ?? const <UserModel>[])
                                  .where((teacher) =>
                                      teacher.institutionId == null ||
                                      teacher.institutionId == _institution.id)
                                  .toList();
                          if (teachers.isEmpty)
                            return const Center(
                                child: Text('No hay profesores disponibles.'));
                          return ListView.builder(
                            shrinkWrap: true,
                            itemCount: teachers.length,
                            itemBuilder: (_, index) {
                              final teacher = teachers[index];
                              return ListTile(
                                leading:
                                    CircleAvatar(child: Text(teacher.initials)),
                                title: Text(teacher.name),
                                subtitle: Text(teacher.email),
                                onTap: () async {
                                  try {
                                    await _backendService
                                        .updateUser(teacher.id, {
                                      'institutionId': _institution.id,
                                      'grade': selectedCourseId,
                                    });
                                    if (!mounted || !dialogContext.mounted)
                                      return;
                                    Navigator.pop(dialogContext);
                                    setState(() {});
                                    ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                            content: Text(
                                                'Profesor asignado al curso correctamente.')));
                                  } catch (error) {
                                    if (dialogContext.mounted)
                                      ScaffoldMessenger.of(dialogContext)
                                          .showSnackBar(SnackBar(
                                              content: Text(
                                                  'No se pudo asignar: $error')));
                                  }
                                },
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ]),
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _showAssignDialog(BuildContext context, String role) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          role == AppConstants.roleTeacher
              ? 'Asignar profesor'
              : 'Asignar estudiante',
          style: GoogleFonts.nunito(fontWeight: FontWeight.w700),
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: StreamBuilder<List<UserModel>>(
            stream: _backendService.getAllUsers(limit: 500),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const LoadingWidget(message: 'Cargando usuarios...');
              }

              final users = snapshot.data
                      ?.where(
                        (u) =>
                            u.role == role &&
                            (u.institutionId == null ||
                                u.institutionId == _institution.id),
                      )
                      .toList() ??
                  [];

              if (users.isEmpty) {
                return Text(
                  'No hay usuarios disponibles para asignar.',
                  style: GoogleFonts.nunito(color: AppColors.mediumText),
                );
              }

              return ListView.builder(
                shrinkWrap: true,
                itemCount: users.length,
                itemBuilder: (context, index) {
                  final user = users[index];
                  return ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 0, vertical: 4),
                    leading: CircleAvatar(
                      backgroundColor: AppColors.primaryGreen,
                      child: Text(user.initials,
                          style: GoogleFonts.nunito(color: AppColors.white)),
                    ),
                    title: Text(user.name,
                        style: GoogleFonts.nunito(fontWeight: FontWeight.w700)),
                    subtitle: Text(user.email,
                        style: GoogleFonts.nunito(color: AppColors.lightText)),
                    onTap: () async {
                      if (user.institutionId != null &&
                          user.institutionId == _institution.id) {
                        // Ya asignado a esta institución, cerrar
                        if (context.mounted) Navigator.pop(context);
                        return;
                      }

                      try {
                        final targetInstitutionId = _institution.id.trim();
                        final freshUser =
                            await _backendService.getUserById(user.id);
                        final currentInstitutionId =
                            (freshUser?.institutionId ?? '').trim();

                        if (currentInstitutionId.isNotEmpty &&
                            currentInstitutionId != targetInstitutionId) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Este usuario ya pertenece a otra institución.',
                                  style: GoogleFonts.nunito(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                backgroundColor: AppColors.warning,
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            );
                          }
                          return;
                        }

                        await _backendService.updateUser(user.id, {
                          'institutionId': _institution.id,
                          'institutionName': _institution.name,
                        });
                        // Pequeño delay para que el backend actualice
                        await Future.delayed(const Duration(milliseconds: 600));

                        final confirmedUser =
                            await _backendService.getUserById(user.id);
                        final confirmedInstitutionId =
                            (confirmedUser?.institutionId ?? '').trim();
                        if (confirmedInstitutionId != targetInstitutionId) {
                          throw Exception(
                            'No se pudo confirmar la asignación. Intenta nuevamente.',
                          );
                        }

                        if (!mounted) return;
                        setState(() {});
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Usuario asignado correctamente',
                              style: GoogleFonts.nunito(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            backgroundColor: AppColors.primaryGreen,
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        );
                        if (context.mounted) Navigator.pop(context);
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Error al asignar usuario: $e'),
                              backgroundColor: AppColors.error,
                            ),
                          );
                        }
                      }
                    },
                    trailing: user.institutionId != null
                        ? (user.institutionId == _institution.id
                            ? const Icon(Icons.check_circle_rounded,
                                color: AppColors.primaryGreen)
                            : Tooltip(
                                message: 'Asignado a otra institución',
                                child: Icon(Icons.link_rounded,
                                    color: AppColors.lightText),
                              ))
                        : null,
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  void _showCreateCourseDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    final parallelCtrl = TextEditingController();
    final descriptionCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool isLoading = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Text(
            'Nuevo curso',
            style: GoogleFonts.nunito(fontWeight: FontWeight.w700),
          ),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _dialogField(
                    nameCtrl,
                    'Nombre del curso',
                    Icons.class_outlined,
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Campo requerido'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  _dialogField(
                    parallelCtrl,
                    'Paralelo (opcional)',
                    Icons.sort_by_alpha_rounded,
                  ),
                  const SizedBox(height: 12),
                  _dialogField(
                    descriptionCtrl,
                    'Descripción opcional',
                    Icons.description_outlined,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: isLoading ? null : () => Navigator.pop(ctx),
              child: Text('Cancelar',
                  style: GoogleFonts.nunito(color: AppColors.mediumText)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryGreen),
              onPressed: isLoading
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDialogState(() => isLoading = true);
                      final navigator = Navigator.of(ctx);
                      final messenger = ScaffoldMessenger.of(context);

                      try {
                        await _backendService.createCourse(
                          CourseModel(
                            id: '',
                            name: nameCtrl.text.trim(),
                            parallel: parallelCtrl.text.trim().isEmpty
                                ? null
                                : parallelCtrl.text.trim(),
                            description: descriptionCtrl.text.trim().isEmpty
                                ? null
                                : descriptionCtrl.text.trim(),
                            institutionId: _institution.id,
                            createdAt: DateTime.now(),
                          ),
                        );

                        if (!mounted) return;
                        navigator.pop();
                        if (mounted) {
                          setState(() => _coursesRefreshKey++);
                        }
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              'Curso creado correctamente',
                              style: GoogleFonts.nunito(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            backgroundColor: AppColors.primaryGreen,
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        );
                      } catch (e) {
                        if (!mounted) return;
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              'Error: $e',
                              style: GoogleFonts.nunito(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            backgroundColor: AppColors.error,
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        );
                      } finally {
                        if (mounted) {
                          setDialogState(() => isLoading = false);
                        }
                      }
                    },
              child: isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2),
                    )
                  : Text('Crear',
                      style: GoogleFonts.nunito(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dialogField(
    TextEditingController ctrl,
    String hint,
    IconData icon, {
    bool obscure = false,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: ctrl,
      obscureText: obscure,
      keyboardType: keyboardType,
      validator: validator,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: Icon(icon, color: AppColors.lightText, size: 20),
        filled: true,
        fillColor: AppColors.backgroundGray,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primaryGreen, width: 2),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }

  Future<void> _downloadInstitutionReport() async {
    setState(() => _isDownloadingReport = true);
    final messenger = ScaffoldMessenger.of(context);

    try {
      final path = await _backendService.downloadInstitutionReport(
        _institution.id,
        institutionName: _institution.name,
      );
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Informe descargado en $path',
            style: GoogleFonts.nunito(fontWeight: FontWeight.w600),
          ),
          backgroundColor: AppColors.primaryGreen,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Error al descargar informe: $e',
            style: GoogleFonts.nunito(fontWeight: FontWeight.w600),
          ),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isDownloadingReport = false);
      }
    }
  }
}
