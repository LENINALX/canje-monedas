import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../models/models.dart';
import '../../services/services.dart';
import '../../widgets/widgets.dart';

/// Gestión de las cuentas que el backend permite administrar: institución y docente.
class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  final _service = BackendService();
  final _searchController = TextEditingController();
  Timer? _debounce;
  bool _showInstitutions = false;
  String _search = '';
  String _state = 'TODOS';
  late Future<List<UserModel>> _users;

  @override
  void initState() {
    super.initState();
    _users = _loadUsers();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<List<UserModel>> _loadUsers() => _service
      .getAllUsers(
        search: _search,
        role: _showInstitutions
            ? AppConstants.roleInstitution
            : AppConstants.roleTeacher,
        estado: _state == 'TODOS' ? null : _state,
        limit: 100,
      )
      .first;

  void _refresh() => setState(() => _users = _loadUsers());

  void _onSearch(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      setState(() {
        _search = value.trim();
        _users = _loadUsers();
      });
    });
  }

  Future<void> _showCreateTeacherDialog() async {
    final institutions = await _service.getInstitutions(limit: 500).first;
    if (!mounted) return;
    if (institutions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Primero crea una institución para asignar al docente.'),
      ));
      return;
    }

    final name = TextEditingController();
    final email = TextEditingController();
    final password = TextEditingController();
    String institutionId = institutions.first.id;

    final created = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Nuevo docente'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Nombre completo'),
              ),
              TextField(
                controller: email,
                keyboardType: TextInputType.emailAddress,
                decoration:
                    const InputDecoration(labelText: 'Correo de acceso'),
              ),
              TextField(
                controller: password,
                obscureText: true,
                decoration:
                    const InputDecoration(labelText: 'Contraseña temporal'),
              ),
              DropdownButtonFormField<String>(
                initialValue: institutionId,
                decoration: const InputDecoration(labelText: 'Institución'),
                items: institutions
                    .map((institution) => DropdownMenuItem(
                          value: institution.id,
                          child: Text(institution.name),
                        ))
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setDialogState(() => institutionId = value);
                  }
                },
              ),
            ]),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () async {
                if (name.text.trim().isEmpty ||
                    !email.text.contains('@') ||
                    password.text.length < 6) {
                  return;
                }
                try {
                  await AuthService().createUser(
                    name: name.text.trim(),
                    email: email.text.trim(),
                    password: password.text,
                    role: AppConstants.roleTeacher,
                    institutionId: institutionId,
                  );
                  if (dialogContext.mounted) {
                    Navigator.pop(dialogContext, true);
                  }
                } catch (error) {
                  if (dialogContext.mounted) {
                    ScaffoldMessenger.of(dialogContext).showSnackBar(
                      SnackBar(content: Text('No se pudo crear: $error')),
                    );
                  }
                }
              },
              child: const Text('Crear'),
            ),
          ],
        ),
      ),
    );
    if (created == true && mounted) {
      _refresh();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Docente creado correctamente.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.backgroundGray,
        appBar: AppBar(
          title: Text('Gestión de usuarios',
              style: GoogleFonts.nunito(fontWeight: FontWeight.w700)),
          actions: [
            if (!_showInstitutions)
              IconButton(
                onPressed: _showCreateTeacherDialog,
                tooltip: 'Crear docente',
                icon: const Icon(Icons.person_add_alt_1_rounded),
              ),
          ],
        ),
        body: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Column(children: [
              TextField(
                controller: _searchController,
                onChanged: _onSearch,
                decoration: InputDecoration(
                  hintText: 'Buscar usuarios...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _search.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            _searchController.clear();
                            _onSearch('');
                          },
                        ),
                ),
              ),
              Row(children: [
                DropdownButton<String>(
                  value: _state,
                  underline: const SizedBox(),
                  items: const [
                    DropdownMenuItem(value: 'TODOS', child: Text('Todos')),
                    DropdownMenuItem(value: 'ACTIVO', child: Text('Activos')),
                    DropdownMenuItem(
                        value: 'INACTIVO', child: Text('Inactivos')),
                  ],
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() {
                      _state = value;
                      _users = _loadUsers();
                    });
                  },
                ),
                const Spacer(),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('Docentes')),
                    ButtonSegment(value: true, label: Text('Instituciones')),
                  ],
                  selected: {_showInstitutions},
                  onSelectionChanged: (value) {
                    setState(() {
                      _showInstitutions = value.first;
                      _users = _loadUsers();
                    });
                  },
                ),
              ]),
            ]),
          ),
          Expanded(child: _buildList()),
        ]),
      );

  Widget _buildList() => FutureBuilder<List<UserModel>>(
        future: _users,
        builder: (_, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingWidget(message: 'Cargando usuarios...');
          }
          if (snapshot.hasError) {
            return EmptyStateWidget(
              emoji: '!',
              title: 'No se pudieron cargar los usuarios',
              subtitle: snapshot.error.toString(),
              actionLabel: 'Reintentar',
              onAction: _refresh,
            );
          }
          final users = snapshot.data ?? const <UserModel>[];
          if (users.isEmpty) {
            return EmptyStateWidget(
              emoji: _showInstitutions ? '🏫' : '👨‍🏫',
              title: _showInstitutions
                  ? 'Sin usuarios institucionales'
                  : 'Sin docentes',
              subtitle: 'No hay registros para los filtros seleccionados.',
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            itemCount: users.length,
            itemBuilder: (_, index) => _userCard(users[index]),
          );
        },
      );

  Widget _userCard(UserModel user) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(18),
        ),
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor:
                _showInstitutions ? AppColors.info : AppColors.primaryGreen,
            child: Icon(
              _showInstitutions
                  ? Icons.account_balance_rounded
                  : Icons.school_rounded,
              color: AppColors.white,
            ),
          ),
          title: Text(user.name,
              style: GoogleFonts.nunito(fontWeight: FontWeight.w700)),
          subtitle: Text(user.email),
          trailing: _status(user.isActive),
        ),
      );

  Widget _status(bool active) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: (active ? AppColors.primaryGreen : AppColors.error)
              .withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(active ? 'Activo' : 'Inactivo',
            style: GoogleFonts.nunito(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: active ? AppColors.primaryGreen : AppColors.error,
            )),
      );
}
