import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'auth_event.dart';
import 'auth_state.dart';
import '../../../data/services/firebase_auth_service.dart';
import '../../../data/services/sticker_logging_service.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final FirebaseAuthService _authService;
  final StickerLoggingService _loggingService;
  StreamSubscription<User?>? _authStateSubscription;

  AuthBloc({
    FirebaseAuthService? authService,
    StickerLoggingService? loggingService,
  })  : _authService = authService ?? FirebaseAuthService(),
        _loggingService = loggingService ?? StickerLoggingService(),
        super(AuthInitial()) {
    
    on<AuthStarted>(_onAuthStarted);
    on<AuthSignInRequested>(_onSignInRequested);
    on<AuthSignOutRequested>(_onSignOutRequested);
    on<AuthUserChanged>(_onUserChanged);
    on<AuthCreateUserRequested>(_onCreateUserRequested);
    on<AuthResetPasswordRequested>(_onResetPasswordRequested);

    // Start listening to auth state changes
    add(AuthStarted());
  }

  Future<void> _onAuthStarted(
    AuthStarted event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());

    // Listen to auth state changes
    _authStateSubscription?.cancel();
    _authStateSubscription = _authService.authStateChanges.listen(
      (user) => add(AuthUserChanged(user?.uid)),
    );

    // Check current user
    final currentUser = _authService.currentUser;
    if (currentUser != null) {
      add(AuthUserChanged(currentUser.uid));
    } else {
      emit(AuthUnauthenticated());
    }
  }

  Future<void> _onSignInRequested(
    AuthSignInRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());

    try {
      final user = await _authService.signInWithEmailAndPassword(
        email: event.email,
        password: event.password,
      );

      if (user != null) {
        if (!user.isActive) {
          await _authService.signOut();
          emit(const AuthError('Your account has been deactivated. Please contact an administrator.'));
          return;
        }

        emit(AuthAuthenticated(user));
        
        // Sync offline queue when user signs in
        await _loggingService.syncOfflineQueue();
      } else {
        emit(const AuthError('Failed to sign in. Please check your credentials.'));
      }
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  Future<void> _onSignOutRequested(
    AuthSignOutRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());

    try {
      await _authService.signOut();
      emit(AuthUnauthenticated());
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  Future<void> _onUserChanged(
    AuthUserChanged event,
    Emitter<AuthState> emit,
  ) async {
    if (event.userId != null) {
      try {
        final user = await _authService.getUserData(event.userId!);
        if (user != null && user.isActive) {
          emit(AuthAuthenticated(user));
        } else {
          emit(AuthUnauthenticated());
        }
      } catch (e) {
        emit(AuthError('Failed to load user data: $e'));
      }
    } else {
      emit(AuthUnauthenticated());
    }
  }

  Future<void> _onCreateUserRequested(
    AuthCreateUserRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());

    try {
      final user = await _authService.createUserAccount(
        email: event.email,
        password: event.password,
        name: event.name,
        role: event.role,
        warehouseId: event.warehouseId,
      );

      if (user != null) {
        emit(AuthUserCreated(user));
      } else {
        emit(const AuthError('Failed to create user account.'));
      }
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  Future<void> _onResetPasswordRequested(
    AuthResetPasswordRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());

    try {
      await _authService.resetPassword(event.email);
      emit(AuthPasswordResetSent(event.email));
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  @override
  Future<void> close() {
    _authStateSubscription?.cancel();
    return super.close();
  }
}
