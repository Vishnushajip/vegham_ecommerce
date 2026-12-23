import 'package:equatable/equatable.dart';

const String superAdminRoleId = 'platform_super_admin';

List<String> _strings(Object? raw) => [
  for (final value in (raw as List<dynamic>? ?? const [])) value.toString(),
];

String _text(Object? raw) => raw is String ? raw : '';

class PermissionAction extends Equatable {
  const PermissionAction({
    required this.action,
    required this.key,
    required this.label,
    required this.grantable,
  });

  final String action;
  final String key;
  final String label;
  final bool grantable;

  static const Map<String, String> _defaultLabels = {
    'view': 'View',
    'create': 'Create',
    'edit': 'Edit',
    'delete': 'Delete',
    'approve': 'Approve',
    'reject': 'Reject',
    'activate': 'Activate',
    'deactivate': 'Deactivate',
    'export': 'Export',
    'manage': 'Manage',
  };

  factory PermissionAction.fromJson(Map<String, dynamic> json) {
    final action = _text(json['action']);
    final custom = json['label'];
    return PermissionAction(
      action: action,
      key: _text(json['key']),
      label: custom is String && custom.isNotEmpty
          ? custom
          : (_defaultLabels[action] ?? action),
      grantable: (json['grantable'] as bool?) ?? false,
    );
  }

  @override
  List<Object?> get props => [action, key, label, grantable];
}

class PermissionModule extends Equatable {
  const PermissionModule({
    required this.key,
    required this.label,
    required this.description,
    required this.actions,
  });

  final String key;
  final String label;
  final String description;
  final List<PermissionAction> actions;

  String get viewKey => '$key.view';

  factory PermissionModule.fromJson(Map<String, dynamic> json) {
    return PermissionModule(
      key: _text(json['key']),
      label: _text(json['label']),
      description: _text(json['description']),
      actions: [
        for (final action in (json['actions'] as List<dynamic>? ?? const []))
          PermissionAction.fromJson(action as Map<String, dynamic>),
      ],
    );
  }

  @override
  List<Object?> get props => [key, label, description, actions];
}

class PermissionCatalog extends Equatable {
  const PermissionCatalog({required this.modules});

  final List<PermissionModule> modules;

  String labelFor(String key) {
    for (final module in modules) {
      for (final action in module.actions) {
        if (action.key == key) return '${module.label}: ${action.label}';
      }
    }
    return key;
  }

  factory PermissionCatalog.fromJson(Map<String, dynamic> json) {
    return PermissionCatalog(
      modules: [
        for (final module in (json['modules'] as List<dynamic>? ?? const []))
          PermissionModule.fromJson(module as Map<String, dynamic>),
      ],
    );
  }

  @override
  List<Object?> get props => [modules];
}

class TeamRole extends Equatable {
  const TeamRole({
    required this.id,
    required this.name,
    required this.description,
    required this.permissions,
    required this.isActive,
    required this.isSystem,
    required this.isPreset,
    required this.memberCount,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String description;
  final List<String> permissions;
  final bool isActive;
  final bool isSystem;
  final bool isPreset;
  final int memberCount;
  final String updatedAt;

  bool get isSuperAdmin => id == superAdminRoleId;
  bool get isPending => id.startsWith('pending-');

  TeamRole copyWith({
    String? id,
    String? name,
    String? description,
    List<String>? permissions,
    bool? isActive,
    bool? isPreset,
    int? memberCount,
  }) {
    return TeamRole(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      permissions: permissions ?? this.permissions,
      isActive: isActive ?? this.isActive,
      isSystem: isSystem,
      isPreset: isPreset ?? this.isPreset,
      memberCount: memberCount ?? this.memberCount,
      updatedAt: DateTime.now().toIso8601String(),
    );
  }

  factory TeamRole.fromJson(Map<String, dynamic> json) {
    return TeamRole(
      id: _text(json['id']),
      name: _text(json['name']),
      description: _text(json['description']),
      permissions: _strings(json['permissions']),
      isActive: (json['isActive'] as bool?) ?? true,
      isSystem: (json['isSystem'] as bool?) ?? false,
      isPreset: (json['isPreset'] as bool?) ?? false,
      memberCount: (json['memberCount'] as num?)?.toInt() ?? 0,
      updatedAt: _text(json['updatedAt']),
    );
  }

  @override
  List<Object?> get props => [
    id,
    name,
    description,
    permissions,
    isActive,
    isSystem,
    isPreset,
    memberCount,
    updatedAt,
  ];
}

class TeamRoleRef extends Equatable {
  const TeamRoleRef({
    required this.id,
    required this.name,
    required this.isActive,
  });

  final String id;
  final String name;
  final bool isActive;

  factory TeamRoleRef.fromJson(Map<String, dynamic> json) {
    return TeamRoleRef(
      id: _text(json['id']),
      name: _text(json['name']),
      isActive: (json['isActive'] as bool?) ?? true,
    );
  }

  @override
  List<Object?> get props => [id, name, isActive];
}

class TeamMember extends Equatable {
  const TeamMember({
    required this.uid,
    required this.name,
    required this.email,
    required this.username,
    required this.loginEmail,
    required this.mobileNumber,
    required this.jobTitle,
    required this.roleIds,
    required this.roles,
    required this.isSuperAdmin,
    required this.isActive,
    required this.mustChangePassword,
    required this.lastLoginAt,
    required this.createdAt,
  });

  final String uid;
  final String name;
  final String email;
  final String username;
  final String loginEmail;
  final String mobileNumber;
  final String jobTitle;
  final List<String> roleIds;
  final List<TeamRoleRef> roles;
  final bool isSuperAdmin;
  final bool isActive;
  final bool mustChangePassword;
  final DateTime? lastLoginAt;
  final String createdAt;

  bool get isPending => uid.startsWith('pending-');

  String get signInName => username.isNotEmpty ? username : loginEmail;

  TeamMember copyWith({
    String? uid,
    String? name,
    String? email,
    String? username,
    String? mobileNumber,
    String? jobTitle,
    List<String>? roleIds,
    List<TeamRoleRef>? roles,
    bool? isActive,
  }) {
    return TeamMember(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      email: email ?? this.email,
      username: username ?? this.username,
      loginEmail: loginEmail,
      mobileNumber: mobileNumber ?? this.mobileNumber,
      jobTitle: jobTitle ?? this.jobTitle,
      roleIds: roleIds ?? this.roleIds,
      roles: roles ?? this.roles,
      isSuperAdmin: (roleIds ?? this.roleIds).contains(superAdminRoleId),
      isActive: isActive ?? this.isActive,
      mustChangePassword: mustChangePassword,
      lastLoginAt: lastLoginAt,
      createdAt: createdAt,
    );
  }

  factory TeamMember.fromJson(Map<String, dynamic> json) {
    return TeamMember(
      uid: _text(json['uid']),
      name: _text(json['name']),
      email: _text(json['email']),
      username: _text(json['username']),
      loginEmail: _text(json['loginEmail']),
      mobileNumber: _text(json['mobileNumber']),
      jobTitle: _text(json['jobTitle']),
      roleIds: _strings(json['roleIds']),
      roles: [
        for (final role in (json['roles'] as List<dynamic>? ?? const []))
          TeamRoleRef.fromJson(role as Map<String, dynamic>),
      ],
      isSuperAdmin: (json['isSuperAdmin'] as bool?) ?? false,
      isActive: json['accountStatus'] != 'SUSPENDED',
      mustChangePassword: (json['mustChangePassword'] as bool?) ?? false,
      lastLoginAt: DateTime.tryParse(_text(json['lastLoginAt']))?.toLocal(),
      createdAt: _text(json['createdAt']),
    );
  }

  @override
  List<Object?> get props => [
    uid,
    name,
    email,
    username,
    loginEmail,
    mobileNumber,
    jobTitle,
    roleIds,
    roles,
    isSuperAdmin,
    isActive,
    mustChangePassword,
    lastLoginAt,
    createdAt,
  ];
}

class IssuedCredentials {
  const IssuedCredentials({
    required this.username,
    required this.loginEmail,
    required this.temporaryPassword,
  });

  final String username;
  final String loginEmail;
  final String temporaryPassword;

  factory IssuedCredentials.fromJson(Map<String, dynamic> json) {
    return IssuedCredentials(
      username: _text(json['username']),
      loginEmail: _text(json['loginEmail']),
      temporaryPassword: _text(json['temporaryPassword']),
    );
  }
}

class CreatedMember {
  const CreatedMember({required this.member, required this.credentials});

  final TeamMember member;
  final IssuedCredentials credentials;
}
