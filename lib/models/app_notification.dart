/// One notification (GET /notifications).
class AppNotification {
  final String id;

  /// order_status, message, comment_reply, comment_like, new_post, ...
  final String type;
  final String title;
  final String? body;
  final Map<String, dynamic> data;
  final bool isRead;
  final DateTime? createdAt;

  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    this.body,
    this.data = const {},
    this.isRead = false,
    this.createdAt,
  });

  String? get orderId => data['order_id'] as String?;
  String? get conversationId => data['conversation_id'] as String?;
  String? get postId => data['post_id'] as String?;

  AppNotification read() => AppNotification(
        id: id, type: type, title: title, body: body, data: data, isRead: true, createdAt: createdAt);

  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
        id: j['id'] as String,
        type: j['type'] as String? ?? '',
        title: j['title'] as String? ?? '',
        body: j['body'] as String?,
        data: j['data'] is Map ? Map<String, dynamic>.from(j['data'] as Map) : const {},
        isRead: j['is_read'] == true,
        createdAt: DateTime.tryParse('${j['created_at'] ?? ''}')?.toLocal(),
      );
}
