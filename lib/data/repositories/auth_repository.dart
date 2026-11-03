import '../services/preferences_service.dart';

class AuthRepository {
  AuthRepository({required PreferencesService preferences})
    : _preferences = preferences;
  final PreferencesService _preferences;
  Future<String?> get fullName => _preferences.fullName;
  Future<bool> hasAccount() async => (await _preferences.username) != null;
  Future<bool> login(String username, String password) =>
      _preferences.validate(username, password);
  Future<void> save(String fullName, String username, String password) =>
      _preferences.saveCredentials(
        fullName: fullName,
        username: username,
        password: password,
      );
}
