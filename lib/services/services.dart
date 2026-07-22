import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/app_constants.dart';
import '../models/models.dart';

class ApiClient {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://premiobuenaspracticasapp.gadbachillero.gob.ec/api',
  );

  static const String _tokenKey = 'api_access_token';
  static const String _userIdKey = 'api_user_id';
  static const String _institutionIdKey = 'api_institution_id';
  static const String _courseIdKey = 'api_course_id';

  Future<Map<String, String>> _headers() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);
    return {
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  Future<void> saveSession(String token, UserModel user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    await prefs.setString(_userIdKey, user.id);
    await prefs.setString(AppConstants.keyUserRole, user.role);
    if (user.institutionId != null && user.institutionId!.isNotEmpty) {
      await prefs.setString(_institutionIdKey, user.institutionId!);
    } else {
      await prefs.remove(_institutionIdKey);
    }
    if (user.courseId != null && user.courseId!.isNotEmpty) {
      await prefs.setString(_courseIdKey, user.courseId!);
    } else {
      await prefs.remove(_courseIdKey);
    }
  }

  Future<String?> get currentUserId async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userIdKey);
  }

  Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userIdKey);
    await prefs.remove(_institutionIdKey);
    await prefs.remove(_courseIdKey);
    await prefs.remove(AppConstants.keyUserRole);
  }

  Future<dynamic> get(String path, {Map<String, dynamic>? queryParams}) =>
      _request('GET', path, queryParams: queryParams);
  Future<dynamic> post(String path, Map<String, dynamic> body) =>
      _request('POST', path, body: body);
  Future<dynamic> put(String path, Map<String, dynamic> body) =>
      _request('PUT', path, body: body);
  Future<dynamic> delete(String path) => _request('DELETE', path);

  Map<String, String> _buildQueryParameters(Map<String, dynamic>? queryParams) {
    if (queryParams == null || queryParams.isEmpty) {
      return <String, String>{};
    }

    final entries = <String, String>{};
    for (final entry in queryParams.entries) {
      final value = entry.value;
      if (value == null) continue;
      final stringValue = value.toString();
      if (stringValue.isNotEmpty) {
        entries[entry.key] = stringValue;
      }
    }
    return entries;
  }

  Future<Uint8List> getBytes(String path) async {
    final uri = Uri.parse('$baseUrl$path');
    final headers = await _headers();
    final response = await http.get(uri, headers: headers);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response.bodyBytes;
    }

    dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } catch (_) {
      // Fall back to the HTTP status below when the backend returns a PDF/error
      // payload that is not JSON.
    }

    if (decoded is Map<String, dynamic>) {
      final message = decoded['message'];
      if (message is List) throw Exception(message.join(', '));
      if (message != null) throw Exception(message.toString());
    }

    throw Exception('Error ${response.statusCode}: ${response.reasonPhrase}');
  }

  Future<dynamic> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, dynamic>? queryParams,
  }) async {
    final uri = Uri.parse('$baseUrl$path').replace(
      queryParameters: _buildQueryParameters(queryParams),
    );
    final headers = await _headers();
    final encodedBody = body == null ? null : jsonEncode(body);
    late http.Response response;

    switch (method) {
      case 'GET':
        response = await http.get(uri, headers: headers);
        break;
      case 'POST':
        response = await http.post(uri, headers: headers, body: encodedBody);
        break;
      case 'PUT':
        response = await http.put(uri, headers: headers, body: encodedBody);
        break;
      case 'DELETE':
        response = await http.delete(uri, headers: headers);
        break;
      default:
        throw Exception('Metodo HTTP no soportado: $method');
    }

    final decoded = response.body.isEmpty ? null : jsonDecode(response.body);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }

    if (decoded is Map<String, dynamic>) {
      final message = decoded['message'];
      if (message is List) throw Exception(message.join(', '));
      if (message != null) throw Exception(message.toString());
    }
    throw Exception('Error ${response.statusCode}: ${response.reasonPhrase}');
  }
}

class AuthService {
  final ApiClient _api = ApiClient();

  int _parseInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  Future<List<dynamic>> _extractList(dynamic data) async {
    if (data is List) {
      return data;
    }

    if (data is Map<String, dynamic>) {
      final candidates = <dynamic>[
        data['data'],
        data['items'],
        data['results'],
      ];

      for (final candidate in candidates) {
        if (candidate is List) {
          return candidate;
        }
      }
    }

    return <dynamic>[];
  }

  Future<UserModel> _hydrateCourseBalance(UserModel user) async {
    if (user.courseId == null || user.courseId!.isEmpty) {
      return user;
    }

    try {
      final deliveriesData =
          await _api.get('/reciclajes/curso/${user.courseId}');
      final deliveries = await _extractList(deliveriesData);
      final totalBottles =
          deliveries.whereType<Map<String, dynamic>>().fold<int>(
                0,
                (sum, item) =>
                    sum + _parseInt(item['kilos'] ?? item['quantity']),
              );
      final totalCoinsEarned = deliveries
          .whereType<Map<String, dynamic>>()
          .fold<int>(
            0,
            (sum, item) =>
                sum + _parseInt(item['puntos_ganados'] ?? item['coinsEarned']),
          );

      final redemptionsData = await _api.get('/canjes/curso/${user.courseId}');
      final redemptions = await _extractList(redemptionsData);
      final totalCoinsSpent = redemptions
          .whereType<Map<String, dynamic>>()
          .fold<int>(
            0,
            (sum, item) =>
                sum + _parseInt(item['puntos_gastados'] ?? item['coinsSpent']),
          );

      return user.copyWith(
        totalCoins: totalCoinsEarned - totalCoinsSpent,
        totalBottles: totalBottles,
      );
    } catch (_) {
      return user;
    }
  }

  Future<UserModel?> signIn(String email, String password) async {
    final data = await _api.post('/auth/login', {
      'email': email.trim(),
      'password': password,
    }) as Map<String, dynamic>;

    var user = UserModel.fromJson(data['usuario'] as Map<String, dynamic>);
    user = await _hydrateCourseBalance(user);
    await _api.saveSession(data['access_token'].toString(), user);

    return user;
  }

  Future<UserModel?> getUserData(String uid) async {
    final data = await _api.get('/usuarios/$uid') as Map<String, dynamic>;
    return UserModel.fromJson(data);
  }

  Future<UserModel?> getCurrentUser() async {
    final data = await _api.get('/auth/profile') as Map<String, dynamic>;
    final user = UserModel.fromJson(data);
    return _hydrateCourseBalance(user);
  }

  Future<void> signOut() => _api.clearSession();

  Future<UserModel> createUser({
    required String email,
    required String password,
    String? name,
    String? nombres,
    String? apellidos,
    String? cedula,
    String? telefono,
    required String role,
    String? studentCode,
    String? grade,
    String? courseId,
    String materia = 'N/A',
    String? institutionId,
    String? institutionName,
  }) async {
    final roleId = await BackendService().getRoleIdForAppRole(role);
    final fallbackName = name?.trim() ?? '';
    final parts = fallbackName.split(RegExp(r'\s+'));
    final safeNombres = nombres?.trim().isNotEmpty == true
        ? nombres!.trim()
        : parts.isEmpty
            ? fallbackName
            : parts.first;
    final safeApellidos = apellidos?.trim().isNotEmpty == true
        ? apellidos!.trim()
        : parts.length > 1
            ? parts.skip(1).join(' ')
            : '';
    final safeCourseId = courseId ?? grade;
    final safeInstitutionId = institutionId?.trim();
    final data = await _api.post('/usuarios', {
      'rol_id': roleId,
      'nombres': safeNombres,
      'apellidos': safeApellidos,
      if (cedula != null && cedula.trim().isNotEmpty) 'cedula': cedula.trim(),
      if (telefono != null && telefono.trim().isNotEmpty)
        'telefono': telefono.trim(),
      'email': email.trim(),
      'password': password,
      if (safeInstitutionId != null &&
          safeInstitutionId.isNotEmpty &&
          safeInstitutionId.toUpperCase() != 'N/A')
        'institucion_id': safeInstitutionId,
      if (safeCourseId != null &&
          safeCourseId.trim().isNotEmpty &&
          safeCourseId.trim().toUpperCase() != 'N/A')
        'curso_id': safeCourseId.trim(),
      'materia': materia.trim().isEmpty ? 'N/A' : materia.trim(),
    }) as Map<String, dynamic>;

    return UserModel.fromJson(data);
  }

  Future<void> resetPassword(String email) async {
    throw Exception(
      'La recuperacion de contrasena debe implementarse en el backend Nest.',
    );
  }
}

String normalizeStateFilter(String? value) {
  if (value == null) return '';
  final normalized = value.trim().toLowerCase();
  if (normalized == 'todos' || normalized == 'all') return '';
  if (normalized == 'activo' || normalized == 'activos') return 'activo';
  if (normalized == 'inactivo' || normalized == 'inactivos') return 'inactivo';
  return normalized;
}

class BackendService {
  final ApiClient _api = ApiClient();
  static Map<String, String>? _roleIdsByName;

  Stream<List<T>> _streamList<T>(Future<List<T>> future) =>
      Stream<List<T>>.fromFuture(future);

  Future<String?> _currentInstitutionId() async {
    final prefs = await SharedPreferences.getInstance();
    final storedInstitutionId = prefs.getString('api_institution_id');
    if (storedInstitutionId != null && storedInstitutionId.isNotEmpty) {
      return storedInstitutionId;
    }

    // Fallback for teacher sessions where institution ID was not persisted
    // at login: resolve it from the current user profile.
    final userId = await _api.currentUserId;
    if (userId == null || userId.isEmpty) {
      return null;
    }

    try {
      final currentUser = await getUserById(userId);
      final resolvedInstitutionId = currentUser?.institutionId?.trim();
      if (resolvedInstitutionId != null && resolvedInstitutionId.isNotEmpty) {
        await prefs.setString('api_institution_id', resolvedInstitutionId);
        return resolvedInstitutionId;
      }
    } catch (_) {
      // Keep null when user lookup is unavailable.
    }

    return null;
  }

  Future<bool> _isInstitutionUser() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(AppConstants.keyUserRole) ==
        AppConstants.roleInstitution;
  }

  Future<bool> _isInstitutionScopedUser() async {
    final prefs = await SharedPreferences.getInstance();
    final role = prefs.getString(AppConstants.keyUserRole);
    return role == AppConstants.roleInstitution ||
        role == AppConstants.roleTeacher;
  }

  Future<List<UserModel>> _filterUsersByInstitution(
    List<UserModel> users,
  ) async {
    if (!await _isInstitutionScopedUser()) return users;
    final institutionId = await _currentInstitutionId();
    // If we cannot resolve institution yet, keep data visible instead of
    // returning an empty list in teacher screens.
    if (institutionId == null || institutionId.isEmpty) return users;
    return users.where((user) => user.institutionId == institutionId).toList();
  }

  Future<Set<String>> _institutionCourseIds() async {
    if (!await _isInstitutionScopedUser()) return <String>{};
    final institutionId = await _currentInstitutionId();
    if (institutionId == null || institutionId.isEmpty) return <String>{};
    final courses =
        await _getCourses(institutionId: institutionId, limit: 1000);
    return courses
        .map((course) => course.id)
        .where((id) => id.isNotEmpty)
        .toSet();
  }

  Stream<Map<String, dynamic>> _streamMap(
          Future<Map<String, dynamic>> future) =>
      Stream<Map<String, dynamic>>.fromFuture(future);

  Future<List<dynamic>> _getList(
    String path, {
    Map<String, dynamic>? queryParams,
  }) async {
    final data = await _api.get(path, queryParams: queryParams);
    if (data is List) {
      return data;
    }

    // Some backend endpoints now return paginated payloads
    // like { data: [...], total, page, limit }.
    if (data is Map<String, dynamic>) {
      final candidates = <dynamic>[
        data['data'],
        data['items'],
        data['results'],
      ];

      for (final candidate in candidates) {
        if (candidate is List) {
          return candidate;
        }
      }
    }

    return <dynamic>[];
  }

  Future<String> getRoleIdForAppRole(String appRole) async {
    _roleIdsByName ??= await _loadRoles();
    final backendRole = appRoleToBackend(appRole);
    final roleId = _roleIdsByName![backendRole];
    if (roleId == null) {
      throw Exception('No existe el rol $backendRole en el backend.');
    }
    return roleId;
  }

  Future<Map<String, String>> _loadRoles() async {
    final roles = await _getList('/usuarios/roles');
    return {
      for (final role in roles.whereType<Map<String, dynamic>>())
        role['nombre'].toString().toUpperCase(): role['id'].toString(),
    };
  }

  Stream<List<UserModel>> getStudents({String? courseId}) {
    return _streamList(_getStudents(courseId: courseId));
  }

  Future<List<UserModel>> _getStudents({String? courseId}) async {
    final isScopedUser = await _isInstitutionScopedUser();
    final institutionId = isScopedUser ? await _currentInstitutionId() : null;

    // Nombre heredado para no romper pantallas existentes: el esquema actual
    // trabaja con cuentas CURSO, no con registros individuales de estudiante.
    var scopedStudents = await _getAllUsers(
      role: AppConstants.roleTeacher,
      institutionId: institutionId,
      limit: 1000,
    );

    // Fallback: if institution filter is not available in session, keep
    // compatibility with previous local scoping logic.
    if (institutionId == null || institutionId.isEmpty) {
      scopedStudents = await _filterUsersByInstitution(scopedStudents);
    }

    if (courseId != null && courseId.trim().isNotEmpty) {
      final normalizedCourse = courseId.trim().toLowerCase();
      scopedStudents = scopedStudents.where((student) {
        final studentCourseId = (student.courseId ?? '').trim().toLowerCase();
        final studentCourseName = (student.grade ?? '').trim().toLowerCase();
        return studentCourseId.isEmpty && studentCourseName.isEmpty ||
            studentCourseId == normalizedCourse ||
            studentCourseName == normalizedCourse ||
            studentCourseName.contains(normalizedCourse);
      }).toList();
    }

    final coursesWithStats =
        await Future.wait(scopedStudents.map(hydrateCourseStats));
    return coursesWithStats
      ..sort((a, b) => b.totalCoins.compareTo(a.totalCoins));
  }

  Stream<List<UserModel>> getAllUsers({
    String? search,
    String? role,
    String? institutionId,
    String? estado,
    int? page,
    int? limit,
  }) {
    return _streamList(
      _getAllUsers(
        search: search,
        role: role,
        institutionId: institutionId,
        estado: estado,
        page: page,
        limit: limit,
      ),
    );
  }

  Future<List<UserModel>> _getAllUsers({
    String? search,
    String? role,
    String? institutionId,
    String? estado,
    int? page,
    int? limit,
  }) async {
    final queryParams = <String, dynamic>{};
    if (search != null && search.trim().isNotEmpty) {
      queryParams['search'] = search.trim();
    }
    if (role != null && role.isNotEmpty) {
      queryParams['rol'] = appRoleToBackend(role);
    }
    if (institutionId != null && institutionId.isNotEmpty) {
      queryParams['institucion_id'] = institutionId;
    }
    final normalizedEstado = normalizeStateFilter(estado);
    if (normalizedEstado.isNotEmpty) {
      queryParams['estado'] = normalizedEstado;
    }
    if (page != null) {
      queryParams['page'] = page;
    }
    if (limit != null) {
      queryParams['limit'] = limit;
    }

    final users = await _getList('/usuarios', queryParams: queryParams);
    final parsedUsers = users
        .whereType<Map<String, dynamic>>()
        .map(UserModel.fromJson)
        .toList();
    return _filterUsersByInstitution(parsedUsers);
  }

  Future<UserModel?> getUserById(String id) async {
    final trimmedId = id.trim();
    if (trimmedId.isEmpty) return null;
    final data = await _api.get('/usuarios/$trimmedId');
    if (data is! Map<String, dynamic>) return null;
    return UserModel.fromJson(data);
  }

  Stream<List<InstitutionModel>> getInstitutions({
    String? search,
    String? estado,
    String? ciudad,
    String? tipo,
    int? page,
    int? limit,
  }) {
    return _streamList(
      _getInstitutions(
        search: search,
        estado: estado,
        ciudad: ciudad,
        tipo: tipo,
        page: page,
        limit: limit,
      ),
    );
  }

  Future<List<InstitutionModel>> _getInstitutions({
    String? search,
    String? estado,
    String? ciudad,
    String? tipo,
    int? page,
    int? limit,
  }) async {
    final queryParams = <String, dynamic>{};
    if (search != null && search.trim().isNotEmpty) {
      queryParams['search'] = search.trim();
    }
    final normalizedEstado = normalizeStateFilter(estado);
    if (normalizedEstado.isNotEmpty) {
      queryParams['estado'] = normalizedEstado;
    }
    if (ciudad != null && ciudad.isNotEmpty) {
      queryParams['ciudad'] = ciudad;
    }
    if (tipo != null && tipo.isNotEmpty) {
      queryParams['tipo'] = tipo;
    }
    if (page != null) {
      queryParams['page'] = page;
    }
    if (limit != null) {
      queryParams['limit'] = limit;
    }

    final institutions =
        await _getList('/instituciones', queryParams: queryParams);
    final parsedInstitutions = institutions
        .whereType<Map<String, dynamic>>()
        .map(InstitutionModel.fromJson)
        .toList();

    if (await _isInstitutionUser()) {
      final institutionId = await _currentInstitutionId();
      return parsedInstitutions
          .where((institution) => institution.id == institutionId)
          .toList()
        ..sort((a, b) => a.name.compareTo(b.name));
    }

    return parsedInstitutions..sort((a, b) => a.name.compareTo(b.name));
  }

  Future<InstitutionModel> createInstitution(
      InstitutionModel institution) async {
    final data = await _api.post('/instituciones', institution.toJson());
    if (data is Map<String, dynamic>) {
      return InstitutionModel.fromJson({
        ...data,
        if (data['email'] == null) 'email': institution.email,
        if (data['userId'] == null) 'userId': institution.userId,
      });
    }

    final institutions = await _getInstitutions();
    return institutions.firstWhere(
      (item) =>
          item.name.trim().toLowerCase() ==
          institution.name.trim().toLowerCase(),
      orElse: () => institution,
    );
  }

  Future<void> updateInstitution(String id, Map<String, dynamic> data) async {
    await _api.put('/instituciones/$id', {
      if (data['name'] != null) 'nombre': data['name'],
      if (data['nombre'] != null) 'nombre': data['nombre'],
      if (data['description'] != null) 'codigo': data['description'],
      if (data['codigo'] != null) 'codigo': data['codigo'],
    });
  }

  Stream<List<CourseModel>> getCourses({
    String? institutionId,
    String? search,
    String? estado,
    int? page,
    int? limit,
  }) {
    return _streamList(
      _getCourses(
        institutionId: institutionId,
        search: search,
        estado: estado,
        page: page,
        limit: limit,
      ),
    );
  }

  Future<List<CourseModel>> _getCourses({
    String? institutionId,
    String? search,
    String? estado,
    int? page,
    int? limit,
  }) async {
    final queryParams = <String, dynamic>{};
    if (search != null && search.trim().isNotEmpty) {
      queryParams['search'] = search.trim();
    }
    if (institutionId != null && institutionId.trim().isNotEmpty) {
      queryParams['institucion_id'] = institutionId.trim();
    }

    // El API de cursos espera el filtro booleano `activo`. Usar el listado
    // general permite combinarlo con `institucion_id`, búsqueda y paginación;
    // el endpoint /cursos/institucion/:id solo devolvía activos e ignoraba
    // esos filtros.
    final normalizedEstado = normalizeStateFilter(estado);
    if (normalizedEstado == 'activo') {
      queryParams['activo'] = true;
    } else if (normalizedEstado == 'inactivo') {
      queryParams['activo'] = false;
    }
    if (page != null) {
      queryParams['page'] = page;
    }
    if (limit != null) {
      queryParams['limit'] = limit;
    }

    final courses = await _getList('/cursos', queryParams: queryParams);
    return courses
        .whereType<Map<String, dynamic>>()
        .map(CourseModel.fromJson)
        .toList()
      ..sort((a, b) => a.displayName.compareTo(b.displayName));
  }

  Future<CourseModel> createCourse(CourseModel course) async {
    final data = await _api.post('/cursos', course.toJson());
    if (data is Map<String, dynamic>) {
      return CourseModel.fromJson(data);
    }
    return course;
  }

  Future<CourseModel> createCourseWithAccount(
    CourseModel course, {
    required String email,
    required String password,
  }) async {
    final data = await _api.post('/cursos/con-cuenta', {
      ...course.toJson(),
      'email': email.trim(),
      'password': password,
      'nombres': course.displayName,
    });
    return CourseModel.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<void> updateCourse(String id, Map<String, dynamic> data) async {
    await _api.put('/cursos/$id', {
      if (data['name'] != null) 'nombre': data['name'],
      if (data['parallel'] != null) 'paralelo': data['parallel'],
      if (data['description'] != null) 'descripcion': data['description'],
      if (data['institutionId'] != null)
        'institucion_id': data['institutionId'],
      if (data['isActive'] != null) 'activo': data['isActive'],
    });
  }

  Future<void> deleteCourse(String id) async {
    await _api.delete('/cursos/$id');
  }

  Stream<List<UserModel>> getUsersByInstitution(
    String institutionId, {
    String? search,
    String? role,
    String? estado,
    int? page,
    int? limit,
  }) {
    return _streamList(
      _getAllUsers(
        search: search,
        role: role,
        institutionId: institutionId,
        estado: estado,
        page: page,
        limit: limit,
      ),
    );
  }

  Future<List<UserModel>> searchStudents(String query,
      {String? courseId}) async {
    final students = await _getStudents(courseId: courseId);
    final text = query.toLowerCase();
    return students
        .where(
          (user) =>
              user.name.toLowerCase().contains(text) ||
              (user.studentCode?.toLowerCase().contains(text) ?? false),
        )
        .toList();
  }

  Future<void> registerDelivery(
    DeliveryModel delivery, {
    String? studentInstitutionId,
  }) async {
    final courseId = await _courseIdForAccount(delivery.studentId);
    if (courseId == null || courseId.isEmpty) {
      throw Exception('La cuenta CURSO no tiene un curso asociado.');
    }
    await _api.post('/reciclajes', {
      'curso_id': courseId,
      'kilos': delivery.quantity,
    });
  }

  Future<void> registerCourseRecycling({
    required String courseId,
    required int kilos,
  }) =>
      _api.post('/reciclajes', {'curso_id': courseId, 'kilos': kilos});

  Future<Map<String, dynamic>> getCourseStats(String courseId) async {
    final data = await _api.get('/estadisticas/curso/$courseId');
    return Map<String, dynamic>.from(data as Map);
  }

  Future<Map<String, dynamic>> getInstitutionStats(String institutionId) async {
    final data = await _api.get('/estadisticas/institucion/$institutionId');
    return Map<String, dynamic>.from(data as Map);
  }

  Stream<List<DeliveryModel>> getInstitutionDeliveries(String institutionId) =>
      _streamList(_getInstitutionDeliveries(institutionId));

  Future<List<DeliveryModel>> _getInstitutionDeliveries(
    String institutionId,
  ) async {
    // Se consulta cada curso de la institución en vez de depender del
    // endpoint institucional. Así el historial funciona también con APIs
    // desplegadas que no incluyen correctamente la relación curso.
    final courses = await _getCourses(institutionId: institutionId, limit: 500);
    final deliveriesByCourse = await Future.wait(
      courses.map((course) => _getDeliveries('/reciclajes/curso/${course.id}')),
    );
    final deliveries = deliveriesByCourse.expand((items) => items).toList()
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return deliveries;
  }

  Future<CourseModel> getCourse(String courseId) async {
    final data = await _api.get('/cursos/$courseId');
    return CourseModel.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<List<CourseModel>> getInstitutionCourseRanking(
    String institutionId,
  ) async {
    final data =
        await _getList('/estadisticas/ranking/institucion/$institutionId');
    return data
        .whereType<Map<String, dynamic>>()
        .map(CourseModel.fromJson)
        .toList();
  }

  /// Ranking vigente: los puntos pertenecen al curso, no a estudiantes.
  Future<List<UserModel>> getCourseRankingByInstitution(
    String institutionId, {
    int limit = 30,
  }) async {
    if (institutionId.trim().isEmpty) return <UserModel>[];
    final courses = await getInstitutionCourseRanking(institutionId);
    final ranking = courses
        .map(
          (course) => UserModel(
            id: course.id,
            name: course.displayName,
            email: '',
            role: AppConstants.roleStudent,
            grade: course.displayName,
            courseId: course.id,
            institutionId: institutionId,
            totalCoins: course.points,
            createdAt: course.createdAt,
            isActive: course.isActive,
          ),
        )
        .toList()
      ..sort((a, b) => b.totalCoins.compareTo(a.totalCoins));
    return limit > 0 ? ranking.take(limit).toList() : ranking;
  }

  // Código heredado de estudiantes individuales y tipos de botella: queda
  // desactivado porque el flujo vigente registra kilogramos por curso.

  Stream<List<DeliveryModel>> getStudentDeliveries(String studentId) {
    // Compatibilidad de pantallas heredadas: studentId ahora es el id de la
    // cuenta CURSO. No se consulta ningun endpoint de estudiante individual.
    return _streamList(_getDeliveriesForCourseAccount(studentId));
  }

  Stream<List<DeliveryModel>> getCourseDeliveries(String courseId) =>
      _streamList(_getDeliveries('/reciclajes/curso/$courseId'));

  Stream<List<DeliveryModel>> getTeacherDeliveries(String teacherId) {
    // Las cuentas de docente fueron fusionadas en CURSO.
    return _streamList(_getDeliveriesForCourseAccount(teacherId));
  }

  Future<String?> _courseIdForAccount(String accountId) async {
    final trimmedId = accountId.trim();
    if (trimmedId.isEmpty) return null;

    final prefs = await SharedPreferences.getInstance();
    final currentUserId = await _api.currentUserId;
    if (trimmedId == currentUserId) {
      final sessionCourseId = prefs.getString('api_course_id')?.trim();
      if (sessionCourseId != null && sessionCourseId.isNotEmpty) {
        return sessionCourseId;
      }
    }

    try {
      final account = await getUserById(trimmedId);
      final courseId = account?.courseId?.trim();
      if (courseId != null && courseId.isNotEmpty) {
        return courseId;
      }
    } catch (_) {
      // El identificador puede venir ya como curso desde pantallas nuevas.
    }
    return trimmedId;
  }

  Future<List<DeliveryModel>> _getDeliveriesForCourseAccount(
    String accountId,
  ) async {
    final courseId = await _courseIdForAccount(accountId);
    if (courseId == null || courseId.isEmpty) return <DeliveryModel>[];
    return _getDeliveries('/reciclajes/curso/$courseId');
  }

  Stream<List<DeliveryModel>> getAllDeliveries() {
    return _streamList(_getDeliveries('/reciclajes'));
  }

  Future<List<DeliveryModel>> _getDeliveries(String path) async {
    final deliveries = await _getList(path);
    final parsedDeliveries = deliveries
        .whereType<Map<String, dynamic>>()
        .map(DeliveryModel.fromJson)
        .toList();

    if (await _isInstitutionUser()) {
      final scopedCourseIds = await _institutionCourseIds();
      if (scopedCourseIds.isEmpty) return [];
      return parsedDeliveries
          .where((delivery) => scopedCourseIds.contains(delivery.studentId))
          .toList();
    }

    return parsedDeliveries;
  }

  Stream<List<RewardModel>> getRewards() {
    return getAllRewards()
        .map((items) => items.where((r) => r.isActive).toList());
  }

  Stream<List<RewardModel>> getAllRewards() {
    return _streamList(_getRewards());
  }

  Future<List<RewardModel>> _getRewards() async {
    final rewards = await _getList('/premios');
    return rewards
        .whereType<Map<String, dynamic>>()
        .map(RewardModel.fromJson)
        .toList();
  }

  Future<void> createReward(RewardModel reward) async {
    await _api.post('/premios', reward.toJson());
  }

  Future<void> updateReward(String id, Map<String, dynamic> data) async {
    await _api.put('/premios/$id', {
      if (data['name'] != null) 'nombre': data['name'],
      if (data['description'] != null) 'descripcion': data['description'],
      if (data['coinsCost'] != null) 'costo_puntos': data['coinsCost'],
      if (data['stock'] != null) 'stock': data['stock'],
      if (data['imageUrl'] != null) 'imagen': data['imageUrl'],
      if (data['isActive'] != null) 'activo': data['isActive'],
    });
  }

  Future<void> deleteReward(String id) async {
    await _api.delete('/premios/$id');
  }

  Future<void> redeemReward(RedemptionModel redemption) async {
    final courseId = await _courseIdForAccount(redemption.studentId);
    if (courseId == null || courseId.isEmpty) {
      throw Exception('La cuenta CURSO no tiene un curso asociado.');
    }
    await _api.post('/canjes', {
      'curso_id': courseId,
      'premio_id': redemption.rewardId,
    });
  }

  Future<void> updateRedemptionStatus(String id, String status) async {
    final backendStatus = switch (status) {
      'approved' => 'ENTREGADO',
      'rejected' => 'CANCELADO',
      _ => 'PENDIENTE',
    };
    await _api.put('/canjes/$id/estado', {'estado': backendStatus});
  }

  Stream<List<RedemptionModel>> getStudentRedemptions(String studentId) {
    // Compatibilidad de pantallas heredadas: el id corresponde a una cuenta
    // CURSO y se resuelve a curso_id antes de consultar canjes.
    return _streamList(_getRedemptionsForCourseAccount(studentId));
  }

  Stream<List<RedemptionModel>> getCourseRedemptions(String courseId) =>
      _streamList(_getRedemptions('/canjes/curso/$courseId'));

  Future<void> redeemCourseReward({
    required String courseId,
    required String rewardId,
  }) =>
      _api.post('/canjes', {'curso_id': courseId, 'premio_id': rewardId});

  Stream<List<RedemptionModel>> getAllRedemptions() {
    return _streamList(_getRedemptions('/canjes'));
  }

  Future<List<RedemptionModel>> _getRedemptions(String path) async {
    final redemptions = await _getList(path);
    final parsedRedemptions = redemptions
        .whereType<Map<String, dynamic>>()
        .map(RedemptionModel.fromJson)
        .toList();

    if (await _isInstitutionUser()) {
      final scopedCourseIds = await _institutionCourseIds();
      if (scopedCourseIds.isEmpty) return [];
      return parsedRedemptions
          .where((redemption) => scopedCourseIds.contains(redemption.studentId))
          .toList();
    }

    return parsedRedemptions;
  }

  Stream<Map<String, dynamic>> getGlobalStats() {
    return _streamMap(_buildGlobalStats());
  }

  Future<Map<String, dynamic>> _buildGlobalStats() async {
    final deliveries = await _getDeliveries('/reciclajes');
    final redemptions = await _getRedemptions('/canjes');
    return {
      'totalBottles':
          deliveries.fold<int>(0, (sum, item) => sum + item.quantity),
      'totalCoins':
          deliveries.fold<int>(0, (sum, item) => sum + item.coinsEarned),
      'totalDeliveries': deliveries.length,
      'totalRedemptions': redemptions.length,
      'totalCoinsSpent':
          redemptions.fold<int>(0, (sum, item) => sum + item.coinsSpent),
    };
  }

  Stream<List<UserModel>> getRanking({int limit = 20, String? institutionId}) {
    if (institutionId == null || institutionId.isEmpty) {
      return const Stream<List<UserModel>>.empty();
    }
    return _streamList(
      getCourseRankingByInstitution(institutionId, limit: limit),
    );
  }

  Stream<List<UserModel>> getCourseRanking(String courseId, {int limit = 20}) {
    return _streamList(_getCourseRanking(courseId, limit: limit));
  }

  Future<List<UserModel>> _getCourseRanking(
    String courseId, {
    int limit = 20,
  }) async {
    final course = await getCourse(courseId);
    return <UserModel>[
      UserModel(
        id: course.id,
        name: course.displayName,
        email: '',
        role: AppConstants.roleStudent,
        grade: course.displayName,
        courseId: course.id,
        institutionId: course.institutionId,
        totalCoins: course.points,
        createdAt: course.createdAt,
        isActive: course.isActive,
      ),
    ].take(limit).toList();
  }

  Future<List<RedemptionModel>> _getRedemptionsForCourseAccount(
    String accountId,
  ) async {
    final courseId = await _courseIdForAccount(accountId);
    if (courseId == null || courseId.isEmpty) return <RedemptionModel>[];
    return _getRedemptions('/canjes/curso/$courseId');
  }

  Future<UserModel> hydrateCourseStats(UserModel user) async {
    if (user.courseId == null || user.courseId!.isEmpty) {
      return user;
    }

    try {
      final deliveries =
          await _getDeliveries('/reciclajes/curso/${user.courseId}');
      final redemptions =
          await _getRedemptions('/canjes/curso/${user.courseId}');

      final totalBottles = deliveries.fold<int>(
        0,
        (sum, item) => sum + item.quantity,
      );
      final totalCoinsEarned = deliveries.fold<int>(
        0,
        (sum, item) => sum + item.coinsEarned,
      );
      final totalCoinsSpent = redemptions.fold<int>(
        0,
        (sum, item) => sum + item.coinsSpent,
      );

      return user.copyWith(
        totalCoins: totalCoinsEarned - totalCoinsSpent,
        totalBottles: totalBottles,
      );
    } catch (_) {
      return user;
    }
  }

  Future<void> updateUser(String id, Map<String, dynamic> data) async {
    await _api.put('/usuarios/$id', {
      if (data['name'] != null) ..._splitName(data['name'].toString()),
      if (data.containsKey('institutionId'))
        'institucion_id': data['institutionId'],
      if (data.containsKey('grade')) 'curso_id': data['grade'],
      if (data['password'] != null) 'password': data['password'],
      if (data.containsKey('isActive')) 'activo': data['isActive'],
    });
  }

  Map<String, String> _splitName(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    return {
      'nombres': parts.isEmpty ? name : parts.first,
      'apellidos': parts.length > 1 ? parts.skip(1).join(' ') : '',
    };
  }

  Future<void> deleteUser(String id) async {
    await _api.delete('/usuarios/$id');
  }

  Future<String> downloadInstitutionReport(
    String institutionId, {
    String? institutionName,
  }) async {
    if (institutionId.trim().isEmpty) {
      throw Exception('La institucion no tiene un ID valido.');
    }

    final bytes = await _api.getBytes('/reportes/institucion/$institutionId');
    final directory = await _reportDirectory();
    final fileName =
        'informe-${_safeFileName(institutionName ?? institutionId)}.pdf';
    final file = File('${directory.path}${Platform.pathSeparator}$fileName');
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  Future<Directory> _reportDirectory() async {
    final downloads = await getDownloadsDirectory();
    if (downloads != null) return downloads;
    return getApplicationDocumentsDirectory();
  }

  String _safeFileName(String value) {
    final normalized = value
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'\s+'), '-')
        .replaceAll(RegExp(r'[^a-z0-9_-]'), '');
    return normalized.isEmpty ? 'institucion' : normalized;
  }
}
