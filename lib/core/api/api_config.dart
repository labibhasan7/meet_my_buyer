/// Where the FastAPI backend lives (shared with the seller app).
///
/// Defaults to the live Render server. For a local backend pass e.g.
///   flutter run --dart-define=API_BASE_URL=http://localhost:8000/api/v1
/// (Android emulator: http://10.0.2.2:8000/api/v1).
abstract final class ApiConfig {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://meetmyproduct-api.onrender.com/api/v1',
  );
}
