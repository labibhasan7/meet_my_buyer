import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform, kIsWeb;

/// Where the FastAPI backend lives.
///
/// Defaults: web / iOS simulator / desktop use localhost, the Android
/// emulator uses 10.0.2.2 (the host machine). For a real phone or a deployed
/// server pass `--dart-define=API_BASE_URL=http://<host>:8000/api/v1`
abstract final class ApiConfig {
  static const String _override = String.fromEnvironment('API_BASE_URL');

  static String get baseUrl {
    if (_override.isNotEmpty) return _override;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000/api/v1';
    }
    return 'http://localhost:8000/api/v1';
  }
}
