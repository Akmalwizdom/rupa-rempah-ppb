import 'package:flutter/foundation.dart';

import '../../../../data/repositories/auth_repository.dart';
import '../../../../domain/models/app_user.dart';

class AuthViewModel extends ChangeNotifier {
  AuthViewModel({required AuthRepository repository})
    : _repository = repository;
  final AuthRepository _repository;
  bool isLoading = false;
  String? errorMessage;

  void showError(String message) {
    errorMessage = message;
    notifyListeners();
  }

  Future<AppUser?> login(String username, String password) async {
    if (username.trim().isEmpty || password.isEmpty) {
      errorMessage = 'Username dan password wajib diisi.';
      notifyListeners();
      return null;
    }
    return _run(
      () => _repository.login(username: username, password: password),
    );
  }

  Future<AppUser?> register({
    required String fullName,
    required String username,
    required String password,
  }) {
    return _run(
      () => _repository.register(
        fullName: fullName,
        username: username,
        password: password,
      ),
    );
  }

  Future<AppUser?> socialLogin(String token) =>
      _run(() => _repository.socialLogin(token));

  Future<AppUser?> _run(Future<AppUser> Function() action) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      return await action();
    } catch (error) {
      errorMessage = error.toString().replaceFirst('Exception: ', '');
      return null;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
