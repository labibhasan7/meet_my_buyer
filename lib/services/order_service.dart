import 'package:flutter/foundation.dart';
import 'package:meet_my_app_buyer/core/api/api_client.dart';
import 'package:meet_my_app_buyer/models/buyer_details.dart';
import 'package:meet_my_app_buyer/models/buyer_order.dart';
import 'package:meet_my_app_buyer/models/cart_item_model.dart';

/// Buyer-side orders. Only /buyer/... endpoints: the seller-side /orders and
/// /checkouts would create a seller account for the caller.
class OrderService {
  OrderService({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  /// Tells the seller a checkout was started (shown to them as an
  /// "incomplete order" if never placed). Best effort: never throws.
  Future<void> startCheckout({
    required String sellerId,
    required List<CartItem> items,
    BuyerDetails? buyer,
  }) async {
    if (items.isEmpty) return;
    try {
      await _client.post('/buyer/checkouts', {
        'seller_id': sellerId,
        'items': items.map((i) => i.toOrderItem()).toList(),
        if (buyer != null) 'buyer': buyer.toCheckoutJson(),
      });
    } catch (e) {
      debugPrint('startCheckout ignored error: $e');
    }
  }

  /// Tells the server the buyer left checkout: checkouts with these sellers
  /// that weren't ordered become "incomplete orders" for the seller right
  /// away. Best effort: never throws.
  Future<void> leaveCheckout(List<String> sellerIds) async {
    if (sellerIds.isEmpty) return;
    try {
      await _client.post('/buyer/checkouts/leave', {'seller_ids': sellerIds});
    } catch (e) {
      debugPrint('leaveCheckout ignored error: $e');
    }
  }

  /// Places one order with one seller. The server prices it.
  Future<BuyerOrder> placeOrder({
    required String sellerId,
    required BuyerDetails buyer,
    required List<CartItem> items,
    String? note,
  }) async {
    final body = await _client.post('/buyer/orders', {
      'seller_id': sellerId,
      'buyer': buyer.toOrderJson(),
      'items': items.map((i) => i.toOrderItem()).toList(),
      if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
    });
    return BuyerOrder.fromJson(Map<String, dynamic>.from(body as Map));
  }

  /// The buyer's own orders, newest first.
  Future<List<BuyerOrder>> listOrders({int limit = 30, int offset = 0}) async {
    final body = await _client.get('/buyer/orders', query: {'limit': '$limit', 'offset': '$offset'});
    return (body as List)
        .whereType<Map>()
        .map((m) => BuyerOrder.fromJson(Map<String, dynamic>.from(m)))
        .toList();
  }

  Future<BuyerOrder> getOrder(String id) async {
    final body = await _client.get('/buyer/orders/$id');
    return BuyerOrder.fromJson(Map<String, dynamic>.from(body as Map));
  }

  /// Only allowed while the order is "new"; otherwise the server answers 409
  /// with a message telling the buyer to contact the seller.
  Future<BuyerOrder> cancelOrder(String id, {String? reason}) async {
    final body = await _client.post('/buyer/orders/$id/cancel', {
      'reason': (reason == null || reason.trim().isEmpty) ? null : reason.trim(),
    });
    return BuyerOrder.fromJson(Map<String, dynamic>.from(body as Map));
  }
}
