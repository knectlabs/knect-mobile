import 'dart:convert';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/async/async_value.dart';
import '../../../core/network/api_client.dart';
import '../data/auth_repository.dart';

class PasswordState {
  const PasswordState({this.busy = false, this.complete = false, this.error});
  final bool busy;
  final bool complete;
  final String? error;
}

String? newPasswordError(String password, String confirmation) {
  if (password != confirmation) return 'Passwords do not match.';
  if (password.length < 10 ||
      utf8.encode(password).length > 72 ||
      !RegExp('[A-Za-z]').hasMatch(password) ||
      !RegExp(r'\d').hasMatch(password)) {
    return 'Use 10–72 bytes, including a letter and a number.';
  }
  return null;
}

class PasswordCubit extends Cubit<PasswordState> {
  PasswordCubit(this.repository) : super(const PasswordState());
  final AuthRepository repository;

  Future<void> request(String email) async {
    if (state.busy) return;
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email.trim())) {
      emit(const PasswordState(error: 'Enter a valid email address.'));
      return;
    }
    await _run(() => repository.requestPasswordReset(email.trim()));
  }

  Future<void> change(
      String current, String password, String confirmation) async {
    if (state.busy) return;
    final error = current.isEmpty
        ? 'Enter your current password.'
        : newPasswordError(password, confirmation);
    if (error != null) {
      emit(PasswordState(error: error));
      return;
    }
    await _run(() => repository.changePassword(current, password));
  }

  Future<void> _run(Future<void> Function() action) async {
    emit(const PasswordState(busy: true));
    try {
      await action();
      if (!isClosed) emit(const PasswordState(complete: true));
    } catch (error) {
      final failure = apiFailureOf(error);
      final message = switch (failure.code) {
        'CURRENT_PASSWORD_INVALID' => 'Current password is incorrect.',
        'PASSWORD_UNCHANGED' => 'Choose a different password.',
        'SESSION_REFRESH_REQUIRED' =>
          'Sign in again before changing your password.',
        'EMAIL_NOT_REGISTERED' => failure.message.isNotEmpty
            ? failure.message
            : 'This email is not registered.',
        'ACCOUNT_NOT_ACTIVE' => failure.message.isNotEmpty
            ? failure.message
            : 'Account is not active. Contact HR.',
        'TOO_MANY_REQUESTS' ||
        'THROTTLER_LIMIT' =>
          'Too many attempts. Try again later.',
        _ => failureMessage(failure),
      };
      if (!isClosed) emit(PasswordState(error: message));
    }
  }
}
