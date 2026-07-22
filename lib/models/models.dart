import '../core/constants/app_constants.dart';

DateTime _dateFromJson(dynamic value) {
  if (value is DateTime) return value;
  if (value is String && value.isNotEmpty) {
    return DateTime.tryParse(value) ?? DateTime.now();
  }
  return DateTime.now();
}

int _intFromJson(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}

String? _idFromJson(dynamic value) {
  if (value == null) return null;
  if (value is Map) return value['id']?.toString();
  final text = value.toString().trim();
  return text.isEmpty ? null : text;
}

String _backendRoleToApp(dynamic value) {
  final role = value?.toString().toUpperCase() ?? '';
  switch (role) {
    case 'ADMIN':
      return AppConstants.roleSuperAdmin;
    case 'INSTITUCION':
      return AppConstants.roleInstitution;
    case 'DOCENTE':
      return AppConstants.roleTeacher;
    default:
      return value?.toString() ?? AppConstants.roleTeacher;
  }
}

String appRoleToBackend(String value) {
  switch (value) {
    case AppConstants.roleSuperAdmin:
      return 'ADMIN';
    case AppConstants.roleInstitution:
      return 'INSTITUCION';
    case AppConstants.roleTeacher:
      return 'DOCENTE';
    default:
      return value.toUpperCase();
  }
}

class UserModel {
  final String id;
  final String name;
  final String email;
  final String role;
  final String? avatarUrl;
  final String? studentCode;
  final String? grade;
  final String? courseId;
  final String? institutionId;
  final String? institutionName;
  final int totalCoins;
  final int totalBottles;
  final DateTime createdAt;
  final bool isActive;

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.avatarUrl,
    this.studentCode,
    this.grade,
    this.courseId,
    this.institutionId,
    this.institutionName,
    this.totalCoins = 0,
    this.totalBottles = 0,
    required this.createdAt,
    this.isActive = true,
  });

  bool get isStudent => role == AppConstants.roleStudent;
  bool get isTeacher => role == AppConstants.roleTeacher;
  bool get isSuperAdmin => role == AppConstants.roleSuperAdmin;
  bool get hasInstitution => institutionId != null;

  String get initials {
    final safeName = name.trim();
    if (safeName.isEmpty) return '--';
    final parts = safeName.split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return safeName.substring(0, safeName.length >= 2 ? 2 : 1).toUpperCase();
  }

  factory UserModel.fromJson(Map<String, dynamic> data) {
    final usuario = data['usuario'] is Map<String, dynamic>
        ? data['usuario'] as Map<String, dynamic>
        : data;
    final rol = usuario['rol'];
    final rolNombre = rol is Map<String, dynamic> ? rol['nombre'] : rol;
    final nombres = (usuario['nombres'] ?? usuario['name'] ?? '').toString();
    final apellidos = (usuario['apellidos'] ?? '').toString();
    final usuarioId = usuario['id']?.toString();

    return UserModel(
      id: (usuarioId ?? '').toString(),
      name: (usuario['name'] ?? '$nombres $apellidos').toString().trim(),
      email: (usuario['email'] ?? '').toString(),
      role: _backendRoleToApp(rolNombre),
      avatarUrl: usuario['foto_perfil'] ?? usuario['avatarUrl'],
      grade: usuario['curso']?['nombre']?.toString() ?? usuario['grade'],
      courseId: _idFromJson(usuario['curso_id'] ?? usuario['courseId']),
      institutionId: _idFromJson(usuario['institucion_id'] ??
          usuario['institutionId'] ??
          usuario['institucion'] ??
          usuario['curso']?['institucion_id']),
      institutionName: usuario['institucion']?['nombre'] ??
          usuario['institucion']?['name'] ??
          usuario['institutionName'],
      totalCoins: _intFromJson(usuario['totalCoins']),
      totalBottles: 0,
      createdAt: _dateFromJson(usuario['created_at'] ?? usuario['createdAt']),
      isActive: usuario['activo'] ?? usuario['isActive'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    final parts = name.trim().split(RegExp(r'\s+'));
    return {
      'nombres': parts.isEmpty ? name : parts.first,
      'apellidos': parts.length > 1 ? parts.skip(1).join(' ') : '',
      'email': email,
      'foto_perfil': avatarUrl,
      'institucion_id': institutionId,
      'activo': isActive,
    };
  }

  UserModel copyWith({
    String? name,
    String? avatarUrl,
    String? grade,
    String? courseId,
    String? institutionId,
    String? institutionName,
    int? totalCoins,
    int? totalBottles,
    bool? isActive,
  }) {
    return UserModel(
      id: id,
      name: name ?? this.name,
      email: email,
      role: role,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      studentCode: studentCode,
      grade: grade ?? this.grade,
      courseId: courseId ?? this.courseId,
      institutionId: institutionId ?? this.institutionId,
      institutionName: institutionName ?? this.institutionName,
      totalCoins: totalCoins ?? this.totalCoins,
      totalBottles: totalBottles ?? this.totalBottles,
      createdAt: createdAt,
      isActive: isActive ?? this.isActive,
    );
  }
}

class InstitutionModel {
  final String id;
  final String name;
  final String? description;
  final String? email;
  final String? userId;
  final DateTime createdAt;

  InstitutionModel({
    required this.id,
    required this.name,
    this.description,
    this.email,
    this.userId,
    required this.createdAt,
  });

  factory InstitutionModel.fromJson(Map<String, dynamic> data) {
    return InstitutionModel(
      id: (data['id'] ?? '').toString(),
      name: (data['nombre'] ?? data['name'] ?? '').toString(),
      description: data['description'] ?? data['descripcion'] ?? data['codigo'],
      email: data['email'],
      userId: data['userId'],
      createdAt: _dateFromJson(data['created_at'] ?? data['createdAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'nombre': name,
      'codigo': description?.isNotEmpty == true
          ? description
          : name.toUpperCase().replaceAll(RegExp(r'\s+'), '_'),
    };
  }
}

class CourseModel {
  final String id;
  final String name;
  final String? parallel;
  final String? description;
  final String? institutionId;
  final bool isActive;
  final int points;
  final DateTime createdAt;

  CourseModel({
    required this.id,
    required this.name,
    this.parallel,
    this.description,
    this.institutionId,
    this.isActive = true,
    this.points = 0,
    required this.createdAt,
  });

  String get displayName {
    final safeParallel = parallel?.trim();
    return safeParallel == null || safeParallel.isEmpty
        ? name
        : '$name - $safeParallel';
  }

  factory CourseModel.fromJson(Map<String, dynamic> data) {
    return CourseModel(
      id: (data['id'] ?? '').toString(),
      name: (data['nombre'] ?? data['name'] ?? '').toString(),
      parallel: data['paralelo'] ?? data['parallel'],
      description: data['descripcion'] ?? data['description'],
      institutionId: _idFromJson(data['institucion_id'] ??
          data['institutionId'] ??
          data['institucion']),
      isActive: data['activo'] ?? data['isActive'] ?? true,
      points: _intFromJson(data['puntos'] ?? data['points']),
      createdAt: _dateFromJson(data['created_at'] ?? data['createdAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'nombre': name,
      if (parallel != null && parallel!.trim().isNotEmpty) 'paralelo': parallel,
      if (description != null && description!.trim().isNotEmpty)
        'descripcion': description,
      if (institutionId != null && institutionId!.trim().isNotEmpty)
        'institucion_id': institutionId,
      'activo': isActive,
    };
  }
}

class DeliveryModel {
  final String id;
  final String studentId;
  final String studentName;
  final String teacherId;
  final String teacherName;
  final String bottleSize;
  final int quantity;
  final int coinsEarned;
  final DateTime timestamp;
  final String? note;

  DeliveryModel({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.teacherId,
    required this.teacherName,
    required this.bottleSize,
    required this.quantity,
    required this.coinsEarned,
    required this.timestamp,
    this.note,
  });

  factory DeliveryModel.fromJson(Map<String, dynamic> data) {
    final curso = data['curso'] as Map<String, dynamic>?;
    final registradoPor = data['registrado_por'] as Map<String, dynamic>?;

    return DeliveryModel(
      id: (data['id'] ?? '').toString(),
      studentId: (curso?['id'] ?? data['curso_id'] ?? data['studentId'] ?? '')
          .toString(),
      studentName:
          (data['studentName'] ?? curso?['nombre'] ?? '').toString().trim(),
      teacherId: (registradoPor?['id'] ?? data['teacherId'] ?? '').toString(),
      teacherName: (data['teacherName'] ??
              '${registradoPor?['nombres'] ?? ''} ${registradoPor?['apellidos'] ?? ''}')
          .toString()
          .trim(),
      bottleSize: 'kg',
      quantity: _intFromJson(data['kilos'] ?? data['quantity']),
      coinsEarned: _intFromJson(data['puntos_ganados'] ?? data['coinsEarned']),
      timestamp: _dateFromJson(data['created_at'] ?? data['timestamp']),
      note: data['note'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'curso_id': studentId,
      'kilos': quantity,
    };
  }
}

class RewardModel {
  final String id;
  final String name;
  final String description;
  final int coinsCost;
  final int stock;
  final String? imageUrl;
  final String category;
  final bool isActive;
  final DateTime createdAt;

  RewardModel({
    required this.id,
    required this.name,
    required this.description,
    required this.coinsCost,
    required this.stock,
    this.imageUrl,
    required this.category,
    this.isActive = true,
    required this.createdAt,
  });

  bool get isAvailable => isActive && stock > 0;

  factory RewardModel.fromJson(Map<String, dynamic> data) {
    return RewardModel(
      id: (data['id'] ?? '').toString(),
      name: (data['nombre'] ?? data['name'] ?? '').toString(),
      description:
          (data['descripcion'] ?? data['description'] ?? '').toString(),
      coinsCost: _intFromJson(data['costo_puntos'] ?? data['coinsCost']),
      stock: _intFromJson(data['stock']),
      imageUrl: data['imagen'] ?? data['imageUrl'],
      category: (data['category'] ?? 'general').toString(),
      isActive: data['activo'] ?? data['isActive'] ?? true,
      createdAt: _dateFromJson(data['created_at'] ?? data['createdAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'nombre': name,
      'descripcion': description,
      'costo_puntos': coinsCost,
      'stock': stock,
      'imagen': imageUrl,
    };
  }
}

class RedemptionModel {
  final String id;
  final String studentId;
  final String studentName;
  final String rewardId;
  final String rewardName;
  final int coinsSpent;
  final DateTime timestamp;
  final String status;

  RedemptionModel({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.rewardId,
    required this.rewardName,
    required this.coinsSpent,
    required this.timestamp,
    this.status = 'pending',
  });

  factory RedemptionModel.fromJson(Map<String, dynamic> data) {
    final curso = data['curso'] as Map<String, dynamic>?;
    final premio = data['premio'] as Map<String, dynamic>?;

    return RedemptionModel(
      id: (data['id'] ?? '').toString(),
      studentId: (curso?['id'] ?? data['curso_id'] ?? data['studentId'] ?? '')
          .toString(),
      studentName:
          (data['studentName'] ?? curso?['nombre'] ?? '').toString().trim(),
      rewardId: (premio?['id'] ?? data['rewardId'] ?? '').toString(),
      rewardName: (premio?['nombre'] ?? data['rewardName'] ?? '').toString(),
      coinsSpent: _intFromJson(data['puntos_gastados'] ?? data['coinsSpent']),
      timestamp: _dateFromJson(data['created_at'] ?? data['timestamp']),
      status: switch ((data['estado'] ?? data['status'] ?? 'PENDIENTE')
          .toString()
          .toUpperCase()) {
        'ENTREGADO' => 'approved',
        'CANCELADO' => 'rejected',
        _ => 'pending',
      },
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'curso_id': studentId,
      'premio_id': rewardId,
    };
  }
}
