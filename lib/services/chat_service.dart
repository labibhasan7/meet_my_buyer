import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:meet_my_app_buyer/core/api/api_client.dart';
import 'package:meet_my_app_buyer/models/chat.dart';

/// Buyer side of chat (/chats/...). Sending always goes through the backend;
/// new messages also arrive live through Supabase Realtime (see ChatProvider).
class ChatService {
  ChatService({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  /// Opens (or creates) the conversation with a store.
  Future<Conversation> start(String sellerId) async =>
      Conversation.fromJson(Map<String, dynamic>.from(await _client.post('/chats', {'seller_id': sellerId}) as Map));

  Future<Conversation> get(String conversationId) async =>
      Conversation.fromJson(Map<String, dynamic>.from(await _client.get('/chats/$conversationId') as Map));

  Future<List<Conversation>> list({int limit = 30, int offset = 0}) async {
    final body = await _client.get('/chats', query: {'limit': '$limit', 'offset': '$offset'});
    return (body as List).whereType<Map>().map((m) => Conversation.fromJson(Map<String, dynamic>.from(m))).toList();
  }

  Future<int> unreadCount() async {
    final body = await _client.get('/chats/unread');
    return ((body as Map)['count'] as num?)?.toInt() ?? 0;
  }

  /// Oldest first. [before]: created_at of the oldest message already shown.
  Future<List<ChatMessage>> messages(String conversationId, {int limit = 50, DateTime? before}) async {
    final body = await _client.get('/chats/$conversationId/messages', query: {
      'limit': '$limit',
      if (before != null) 'before': before.toUtc().toIso8601String(),
    });
    return (body as List).whereType<Map>().map((m) => ChatMessage.fromJson(Map<String, dynamic>.from(m))).toList();
  }

  Future<ChatMessage> send(
    String conversationId, {
    String? body,
    String? imageUrl,
    String? productId,
    String? orderId,
  }) async {
    final res = await _client.post('/chats/$conversationId/messages', {
      'body': ?body,
      'image_url': ?imageUrl,
      'product_id': ?productId,
      'order_id': ?orderId,
    });
    return ChatMessage.fromJson(Map<String, dynamic>.from(res as Map));
  }

  Future<void> markRead(String conversationId) => _client.post('/chats/$conversationId/read');

  /// Uploads a picked photo; returns its URL for [send].
  Future<String> uploadPhoto(XFile photo) async {
    final bytes = await photo.readAsBytes();
    final name = photo.name.isNotEmpty ? photo.name : 'photo.jpg';
    final res = await _client.postFile(
      '/uploads/chat-image',
      http.MultipartFile.fromBytes('file', bytes, filename: name),
    );
    return (res as Map)['url'] as String;
  }
}
