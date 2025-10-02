import 'package:equatable/equatable.dart';

abstract class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

class AuthStarted extends AuthEvent {}

class AuthSignInRequested extends AuthEvent {
  final String email;
  final String password;

  const AuthSignInRequested({
    required this.email,
    required this.password,
  });

  @override
  List<Object> get props => [email, password];
}

class AuthSignOutRequested extends AuthEvent {}

class AuthUserChanged extends AuthEvent {
  final String? userId;

  const AuthUserChanged(this.userId);

  @override
  List<Object?> get props => [userId];
}

class AuthCreateUserRequested extends AuthEvent {
  final String email;
  final String password;
  final String name;
  final String role;
  final String? warehouseId;

  const AuthCreateUserRequested({
    required this.email,
    required this.password,
    required this.name,
    required this.role,
    this.warehouseId,
  });

  @override
  List<Object?> get props => [email, password, name, role, warehouseId];
}

class AuthResetPasswordRequested extends AuthEvent {
  final String email;

  const AuthResetPasswordRequested(this.email);

  @override
  List<Object> get props => [email];
}
