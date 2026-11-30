import 'package:flutter/foundation.dart';

/// User profile representation returned by the backend.
@immutable
class UserModel {
  const UserModel({
    required this.id,
    this.tenantId,
    required this.username,
    this.firstName,
    this.lastName,
    required this.active,
    required this.roles,
  });

  final String id;
  final String? tenantId;
  final String username;
  final String? firstName;
  final String? lastName;
  final bool active;
  final List<String> roles;

  /// User friendly display name combining first and last name when available.
  String get displayName {
    if (firstName != null && firstName!.trim().isNotEmpty) {
      if (lastName != null && lastName!.trim().isNotEmpty) {
        return '${firstName!.trim()} ${lastName!.trim()}';
      }
      return firstName!.trim();
    }
    return username;
  }

  /// Role verification helpers matching backend RoleName constants.
  bool hasRole(String role) => roles.contains(role);
  bool get isAdministrator => hasRole('ADMINISTRATOR');
  bool get isSeller => hasRole('SELLER');
  bool get isSuperAdmin => hasRole('SUPER_ADMIN');

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final rawRoles = json['roles'];
    final rolesList = rawRoles is List
        ? rawRoles.map((e) => e.toString()).toList()
        : <String>[];

    return UserModel(
      id: json['id'] as String,
      tenantId: json['tenantId'] as String?,
      username: json['username'] as String,
      firstName: json['firstName'] as String?,
      lastName: json['lastName'] as String?,
      active: json['active'] as bool? ?? true,
      roles: rolesList,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'tenantId': tenantId,
    'username': username,
    'firstName': firstName,
    'lastName': lastName,
    'active': active,
    'roles': roles,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserModel &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          tenantId == other.tenantId &&
          username == other.username &&
          firstName == other.firstName &&
          lastName == other.lastName &&
          active == other.active &&
          listEquals(roles, other.roles);

  @override
  int get hashCode =>
      id.hashCode ^
      tenantId.hashCode ^
      username.hashCode ^
      firstName.hashCode ^
      lastName.hashCode ^
      active.hashCode ^
      Object.hashAll(roles);
}
