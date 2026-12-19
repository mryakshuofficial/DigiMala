import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/backend_environment.dart';
import '../../../core/backend/backend_repository_providers.dart';
import '../../../core/backend/supabase_auth_repository.dart';
import '../../../core/sync/sync_controller.dart';
import '../../../core/preferences/app_preferences.dart';
import '../data/remote_auth_repository.dart';
import '../data/local_auth_repository.dart';
import '../domain/auth_models.dart';
import '../domain/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final environment = ref.watch(backendEnvironmentProvider);
  if (environment.mode != BackendMode.local) {
    if (environment.canUseRemote) {
      final backend = ref.watch(backendAuthRepositoryProvider);
      if (backend != null) return RemoteAuthRepository(backend);
    }
    if (environment.canUseSupabase) {
      final supabase = ref.watch(supabaseAuthRepositoryProvider);
      if (supabase != null) return supabase;
    }
  }
  return LocalAuthRepository(ref.watch(sharedPreferencesProvider));
});

final authControllerProvider =
    NotifierProvider<AuthController, AuthControllerState>(AuthController.new);

class AuthControllerState {
  const AuthControllerState({
    required this.session,
    this.isLoading = false,
    this.errorCode,
    this.successCode,
  });

  final AuthSession session;
  final bool isLoading;
  final String? errorCode;
  final String? successCode;

  AuthControllerState copyWith({
    AuthSession? session,
    bool? isLoading,
    String? errorCode,
    String? successCode,
    bool clearMessages = false,
  }) {
    return AuthControllerState(
      session: session ?? this.session,
      isLoading: isLoading ?? this.isLoading,
      errorCode: clearMessages ? null : errorCode ?? this.errorCode,
      successCode: clearMessages ? null : successCode ?? this.successCode,
    );
  }
}

class AuthController extends Notifier<AuthControllerState> {
  @override
  AuthControllerState build() {
    final repo = ref.watch(authRepositoryProvider);
    final initial = repo.currentSession();
    if (repo is SupabaseAuthRepository && initial.isAuthenticated) {
      Future.microtask(() async {
        final refreshed = await repo.refreshProfile();
        if (refreshed != null) {
          state = state.copyWith(session: refreshed);
        }
        await ref
            .read(syncControllerProvider.notifier)
            .syncNow(pullAfterPush: true);
      });
    }
    return AuthControllerState(session: initial);
  }

  Future<bool> updateProfile({
    required String fullName,
    String? preferredLanguage,
  }) async {
    final repo = ref.read(authRepositoryProvider);
    final currentUser = state.session.user;
    if (currentUser == null) return false;
    final cleanName = fullName.trim();
    if (cleanName.isEmpty) return false;
    if (repo is SupabaseAuthRepository) {
      try {
        final updated = await repo.updateProfile(
          fullName: cleanName,
          preferredLanguage: preferredLanguage,
        );
        if (updated != null) {
          state = state.copyWith(session: AuthSession.authenticated(updated));
          return true;
        }
      } on Object {
        return false;
      }
    }
    final updated = AuthUserProfile(
      id: currentUser.id,
      fullName: cleanName,
      mobile: currentUser.mobile,
      email: currentUser.email,
      preferredLanguage: preferredLanguage ?? currentUser.preferredLanguage,
      platformRole: currentUser.platformRole,
    );
    state = state.copyWith(session: AuthSession.authenticated(updated));
    return true;
  }

  Future<bool> signInWithEmail({
    required String email,
    required String password,
  }) {
    return _runSessionAction(
      () => ref
          .read(authRepositoryProvider)
          .signInWithEmail(email: email, password: password),
    );
  }

  Future<bool> signInWithMobile({
    required String countryCode,
    required String mobile,
    required String password,
  }) {
    return _runSessionAction(
      () => ref
          .read(authRepositoryProvider)
          .signInWithMobile(
            countryCode: countryCode,
            mobile: mobile,
            password: password,
          ),
    );
  }

  Future<bool> register(RegistrationDraft draft) async {
    if (state.isLoading) {
      return false;
    }
    state = state.copyWith(isLoading: true, clearMessages: true);
    try {
      final session = await ref.read(authRepositoryProvider).register(draft);
      state = AuthControllerState(session: session, successCode: 'success');
      if (session.isAuthenticated) {
        unawaited(
          ref
              .read(syncControllerProvider.notifier)
              .syncNow(pullAfterPush: true),
        );
      }
      return true;
    } on AuthFailure catch (failure) {
      if (failure.code == 'emailConfirmationRequired') {
        state = state.copyWith(
          isLoading: false,
          successCode: 'confirmEmailSent',
        );
        return false;
      }
      state = state.copyWith(isLoading: false, errorCode: failure.code);
      return false;
    } on Object {
      state = state.copyWith(isLoading: false, errorCode: 'generic');
      return false;
    }
  }

  Future<bool> continueAsGuest() {
    return _runSessionAction(
      () => ref.read(authRepositoryProvider).continueAsGuest(),
    );
  }

  Future<({bool authenticated, bool isRecovery})> handleAuthDeepLink(
    Uri uri,
  ) async {
    final repo = ref.read(authRepositoryProvider);
    if (repo is! SupabaseAuthRepository) {
      return (authenticated: false, isRecovery: false);
    }
    try {
      final result = await repo.handleAuthCallbackUri(uri);
      if (result.session != null && result.session!.isAuthenticated) {
        state = AuthControllerState(
          session: result.session!,
          successCode: 'success',
        );
        unawaited(
          ref
              .read(syncControllerProvider.notifier)
              .syncNow(pullAfterPush: true),
        );
        return (authenticated: true, isRecovery: result.isRecovery);
      }
      return (authenticated: false, isRecovery: result.isRecovery);
    } on AuthFailure catch (failure) {
      state = state.copyWith(errorCode: failure.code);
      return (authenticated: false, isRecovery: false);
    } on Object {
      return (authenticated: false, isRecovery: false);
    }
  }

  Future<void> signOut() async {
    await ref.read(authRepositoryProvider).signOut();
    state = const AuthControllerState(session: AuthSession.unauthenticated());
  }

  Future<bool> sendOtp({
    required AuthIdentifierType type,
    required String identifier,
  }) async {
    return _runVoidAction(
      () => ref
          .read(authRepositoryProvider)
          .sendOtp(type: type, identifier: identifier),
      successCode: 'otpReady',
    );
  }

  Future<bool> sendPasswordResetEmail(String email) async {
    return _runVoidAction(
      () => ref.read(authRepositoryProvider).sendPasswordResetEmail(email),
      successCode: 'resetReady',
    );
  }

  Future<bool> resendRecoveryOtp() async {
    final repo = ref.read(authRepositoryProvider);
    if (repo is SupabaseAuthRepository) {
      return _runVoidAction(repo.resendRecoveryOtp, successCode: 'otpReady');
    }
    clearMessages();
    return true;
  }

  Future<bool> resendOtp({bool isSignup = false}) async {
    final repo = ref.read(authRepositoryProvider);
    if (repo is SupabaseAuthRepository) {
      return _runVoidAction(
        isSignup ? repo.resendSignupOtp : repo.resendRecoveryOtp,
        successCode: 'otpReady',
      );
    }
    clearMessages();
    return true;
  }

  Future<bool> verifySignupOtp(String code) async {
    final repo = ref.read(authRepositoryProvider);
    if (repo is SupabaseAuthRepository) {
      return _runSessionAction(() => repo.verifySignupOtp(code));
    }
    return false;
  }

  Future<bool> verifyOtp(String code) async {
    return _runVoidAction(
      () => ref.read(authRepositoryProvider).verifyOtp(code),
      successCode: 'otpVerified',
    );
  }

  Future<bool> updatePassword(String password) async {
    return _runVoidAction(
      () => ref.read(authRepositoryProvider).updatePassword(password),
      successCode: 'passwordUpdated',
    );
  }

  void clearMessages() {
    state = state.copyWith(clearMessages: true);
  }

  Future<bool> _runSessionAction(Future<AuthSession> Function() action) async {
    if (state.isLoading) {
      return false;
    }
    state = state.copyWith(isLoading: true, clearMessages: true);
    try {
      final session = await action();
      state = AuthControllerState(session: session, successCode: 'success');
      if (session.isAuthenticated) {
        unawaited(
          ref
              .read(syncControllerProvider.notifier)
              .syncNow(pullAfterPush: true),
        );
      }
      return true;
    } on AuthFailure catch (failure) {
      state = state.copyWith(isLoading: false, errorCode: failure.code);
      return false;
    } on Object {
      state = state.copyWith(isLoading: false, errorCode: 'generic');
      return false;
    }
  }

  Future<bool> _runVoidAction(
    Future<void> Function() action, {
    required String successCode,
  }) async {
    if (state.isLoading) {
      return false;
    }
    state = state.copyWith(isLoading: true, clearMessages: true);
    try {
      await action();
      state = state.copyWith(isLoading: false, successCode: successCode);
      return true;
    } on AuthFailure catch (failure) {
      state = state.copyWith(isLoading: false, errorCode: failure.code);
      return false;
    } on Object {
      state = state.copyWith(isLoading: false, errorCode: 'generic');
      return false;
    }
  }
}
