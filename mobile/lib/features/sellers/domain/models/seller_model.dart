import 'package:flutter/foundation.dart';

/// A seller account as returned by `/api/v1/sellers` (backend `UserResponse`).
/// `tenantId` and `roles` are intentionally not modelled: tenant context is
/// server-controlled and every item here is a SELLER by definition.
@immutable
class SellerModel {
  const SellerModel({
    required this.id,
    required this.username,
    this.firstName,
    this.lastName,
    required this.active,
  });

  final String id;
  final String username;
  final String? firstName;
  final String? lastName;
  final bool active;

  /// "First Last", falling back to the username (both names are optional).
  String get displayName {
    final name = [firstName, lastName]
        .where((part) => part != null && part.trim().isNotEmpty)
        .map((part) => part!.trim())
        .join(' ');
    return name.isEmpty ? username : name;
  }

  String get initial => displayName.isEmpty ? '?' : displayName[0].toUpperCase();

  factory SellerModel.fromJson(Map<String, dynamic> json) => SellerModel(
    id: json['id'] as String,
    username: json['username'] as String,
    firstName: json['firstName'] as String?,
    lastName: json['lastName'] as String?,
    active: json['active'] as bool? ?? true,
  );
}
