import 'package:equatable/equatable.dart';

import '../../../core/utils/formatters.dart';

/// Utilisateur connecté (GET /me).
class User extends Equatable {
  const User({
    required this.id,
    required this.identifier,
    required this.fullName,
    required this.role,
    required this.status,
    this.createdAt,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: (json['id'] ?? '').toString(),
      identifier: (json['identifier'] ?? '').toString(),
      fullName: (json['full_name'] ?? '').toString(),
      role: (json['role'] ?? 'user').toString(),
      status: (json['status'] ?? '').toString(),
      createdAt: json['created_at'] == null
          ? null
          : DateTime.tryParse(json['created_at'].toString()),
    );
  }

  final String id;
  final String identifier;
  final String fullName;
  final String role;
  final String status;
  final DateTime? createdAt;

  String get firstName => Formatters.firstName(fullName);
  bool get isActive => status == 'active';

  User copyWith({String? fullName}) {
    return User(
      id: id,
      identifier: identifier,
      fullName: fullName ?? this.fullName,
      role: role,
      status: status,
      createdAt: createdAt,
    );
  }

  @override
  List<Object?> get props => <Object?>[id, identifier, fullName, role, status, createdAt];
}
