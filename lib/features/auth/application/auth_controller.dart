import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../data/auth_repository.dart';
import '../domain/app_user.dart';

/// UI + session state for the auth screens.
///
/// Holds the in-flight flag, the last error message, and the signed-in user
/// (null when logged out). Backed by [AuthRepository] for real backend calls.
class AuthUiState {
  final bool isSubmitting;
  final String? errorMessage;
  final AppUser? user;

  const AuthUiState({
    this.isSubmitting = false,
    this.errorMessage,
    this.user,
  });

  bool get isAuthenticated => user != null;

  AuthUiState copyWith({
    bool? isSubmitting,
    String? errorMessage,
    AppUser? user,
    bool clearError = false,
    bool clearUser = false,
  }) {
    return AuthUiState(
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      user: clearUser ? null : (user ?? this.user),
    );
  }
}

class AuthController extends Notifier<AuthUiState> {
  @override
  AuthUiState build() => const AuthUiState();

  AuthRepository get _repo => ref.read(authRepositoryProvider);

  /// Logs in with email + password. Returns true on success.
  Future<bool> login({required String email, required String password}) {
    return _run(() async {
      await _repo.login(email: email, password: password);
      state = state.copyWith(user: await _repo.me());
    });
  }

  /// Registers a new account. Returns true on success; the UI then moves on
  /// to email verification.
  Future<bool> signup({
    required String name,
    required String email,
    required String password,
  }) {
    return _run(() => _repo.signup(name: name, email: email, password: password));
  }

  /// Verifies the 6-digit email code. On success the user is signed in.
  Future<bool> verifyCode({required String email, required String code}) {
    return _run(() async {
      await _repo.verifyEmail(email: email, code: code);
      state = state.copyWith(user: await _repo.me());
    });
  }

  /// Requests a new verification code be emailed.
  Future<void> resendCode({required String email}) async {
    await _run(() => _repo.resendCode(email: email));
  }

  /// Restores a saved session on launch. Returns true if signed in.
  Future<bool> restoreSession() async {
    final user = await _repo.restoreSession();
    state = state.copyWith(user: user, clearUser: user == null);
    return user != null;
  }

  Future<void> logout() async {
    await _repo.logout();
    state = const AuthUiState();
  }

  /// Requests a password-reset code be emailed.
  Future<bool> forgotPassword({required String email}) {
    return _run(() => _repo.forgotPassword(email: email));
  }

  /// Confirms the 6-digit reset code. Returns the reset token on success,
  /// or null if the code was rejected.
  Future<String?> verifyResetCode({
    required String email,
    required String code,
  }) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      final token = await _repo.verifyResetCode(email: email, code: code);
      state = state.copyWith(isSubmitting: false);
      return token;
    } on ApiException catch (e) {
      state = state.copyWith(isSubmitting: false, errorMessage: e.message);
      return null;
    } catch (_) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: 'Something went wrong. Please try again.',
      );
      return null;
    }
  }

  /// Sets a new password using the token from [verifyResetCode].
  Future<bool> resetPassword({
    required String resetToken,
    required String newPassword,
  }) {
    return _run(() => _repo.resetPassword(
          resetToken: resetToken,
          newPassword: newPassword,
        ));
  }

  void clearError() => state = state.copyWith(clearError: true);

  /// Runs [action] with submitting/error bookkeeping. Returns true if it
  /// completed without throwing.
  Future<bool> _run(Future<void> Function() action) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      await action();
      state = state.copyWith(isSubmitting: false);
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(isSubmitting: false, errorMessage: e.message);
      return false;
    } catch (_) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: 'Something went wrong. Please try again.',
      );
      return false;
    }
  }
}

final authControllerProvider =
    NotifierProvider<AuthController, AuthUiState>(AuthController.new);
