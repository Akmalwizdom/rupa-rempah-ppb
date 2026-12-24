import 'package:flutter/foundation.dart';

class ApiConfig {
  static const _configuredBaseUrl = String.fromEnvironment('API_BASE_URL');

  static String get baseUrl {
    if (_configuredBaseUrl.isNotEmpty) {
      return _configuredBaseUrl.replaceFirst(RegExp(r'/$'), '');
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2/rupa_rempah/api';
    }
    return 'http://localhost/rupa_rempah/api';
  }

  static Uri endpoint(String file, [Map<String, String>? query]) {
    return Uri.parse('$baseUrl/$file').replace(queryParameters: query);
  }
}
