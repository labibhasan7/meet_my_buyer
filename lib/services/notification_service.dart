import 'package:meet_my_app_buyer/core/api/api_client.dart';
import 'package:meet_my_app_buyer/models/app_notification.dart';

/// The buyer's notifications (/notifications). Login required.
class NotificationService {
  NotificationService({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  Future<List<AppNotification>> list({int limit = 30, int offset = 0}) async {
    final body = await _client.get('/notifications', query: {'limit': '$limit', 'offset': '$offset'});
    return (body as List).whereType<Map>().map((m) => AppNotification.fromJson(Map<String, dynamic>.from(m))).toList();
  }

  Future<int> unreadCount() async =>
      (((await _client.get('/notifications/unread')) as Map)['count'] as num?)?.toInt() ?? 0;

  Future<void> markRead(String id) => _client.post('/notifications/$id/read');

  Future<void> markAllRead() => _client.post('/notifications/read');

  /// For phone push (once Firebase is set up).
  Future<void> registerDevice(String token, String platform) =>
      _client.post('/notifications/devices', {'token': token, 'platform': platform});

  Future<void> unregisterDevice(String token) => _client.post('/notifications/devices/remove', {'token': token});
}
