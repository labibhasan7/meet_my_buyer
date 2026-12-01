import 'package:meet_my_app_buyer/core/format.dart';

String? _str(Object? v) {
  if (v is! String) return null;
  final t = v.trim();
  return t.isEmpty ? null : t;
}

double? _num(Object? v) => v is num ? v.toDouble() : double.tryParse('${v ?? ''}');
DateTime? _date(Object? v) => v is String ? DateTime.tryParse(v)?.toLocal() : null;

/// The other side of a conversation (the store, for a buyer).
class ChatParty {
  final String id;
  final String name;
  final String? logoUrl;
  final bool isVerified;
  const ChatParty({required this.id, required this.name, this.logoUrl, this.isVerified = false});

  factory ChatParty.fromJson(Map<String, dynamic> j) => ChatParty(
        id: j['id'] as String,
        name: _str(j['name']) ?? 'Seller',
        logoUrl: _str(j['logo_url']),
        isVerified: j['is_verified'] == true,
      );
}

class Conversation {
  final String id;
  final ChatParty other;
  final DateTime? lastMessageAt;
  final String? lastMessagePreview;
  final int unread;

  const Conversation({
    required this.id,
    required this.other,
    this.lastMessageAt,
    this.lastMessagePreview,
    this.unread = 0,
  });

  factory Conversation.fromJson(Map<String, dynamic> j) => Conversation(
        id: j['id'] as String,
        other: ChatParty.fromJson(Map<String, dynamic>.from(j['other'] as Map)),
        lastMessageAt: _date(j['last_message_at']),
        lastMessagePreview: _str(j['last_message_preview']),
        unread: (j['unread'] as num?)?.toInt() ?? 0,
      );
}

/// A product shown as a card inside a message.
class ChatProductCard {
  final String id;
  final String name;
  final String? imageUrl;
  final String currency;
  final double? priceMin;
  final double? priceMax;
  final int moq;
  final String? unit;
  final bool available;

  const ChatProductCard({
    required this.id,
    required this.name,
    this.imageUrl,
    this.currency = 'BDT',
    this.priceMin,
    this.priceMax,
    this.moq = 1,
    this.unit,
    this.available = true,
  });

  String get priceLabel => formatPriceRange(currency, priceMin, priceMax);

  factory ChatProductCard.fromJson(Map<String, dynamic> j) => ChatProductCard(
        id: j['id'] as String,
        name: _str(j['name']) ?? 'Product',
        imageUrl: _str(j['image_url']),
        currency: _str(j['currency']) ?? 'BDT',
        priceMin: _num(j['price_min']),
        priceMax: _num(j['price_max']),
        moq: (j['moq'] as num?)?.toInt() ?? 1,
        unit: _str(j['unit']),
        available: j['status'] == null || j['status'] == 'active',
      );
}

/// An order shown as a card inside a message.
class ChatOrderCard {
  final String id;
  final String orderNumber;
  final String status;
  final String currency;
  final double total;

  const ChatOrderCard({
    required this.id,
    required this.orderNumber,
    required this.status,
    required this.currency,
    required this.total,
  });

  factory ChatOrderCard.fromJson(Map<String, dynamic> j) => ChatOrderCard(
        id: j['id'] as String,
        orderNumber: _str(j['order_number']) ?? 'Order',
        status: _str(j['status']) ?? 'new',
        currency: _str(j['currency']) ?? 'BDT',
        total: _num(j['total']) ?? 0,
      );
}

class ChatMessage {
  final String id;
  final String conversationId;
  final String senderId;

  /// 'buyer' or 'seller'.
  final String senderRole;
  final String? body;
  final String? imageUrl;
  final String? productId;
  final String? orderId;
  final ChatProductCard? product;
  final ChatOrderCard? order;
  final DateTime? createdAt;

  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.senderRole,
    this.body,
    this.imageUrl,
    this.productId,
    this.orderId,
    this.product,
    this.order,
    this.createdAt,
  });

  bool get fromBuyer => senderRole == 'buyer';

  /// Works for API responses and for Realtime rows (which have no cards).
  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
        id: j['id'] as String,
        conversationId: j['conversation_id'] as String,
        senderId: j['sender_id'] as String,
        senderRole: j['sender_role'] as String? ?? 'buyer',
        body: _str(j['body']),
        imageUrl: _str(j['image_url']),
        productId: _str(j['product_id']),
        orderId: _str(j['order_id']),
        product: j['product'] is Map ? ChatProductCard.fromJson(Map<String, dynamic>.from(j['product'] as Map)) : null,
        order: j['order'] is Map ? ChatOrderCard.fromJson(Map<String, dynamic>.from(j['order'] as Map)) : null,
        createdAt: _date(j['created_at']),
      );

  /// Needs the API to fill in a product/order card it references.
  bool get missingCard => (productId != null && product == null) || (orderId != null && order == null);
}
