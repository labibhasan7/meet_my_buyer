import 'package:flutter/foundation.dart';
import 'package:meet_my_app_buyer/models/buyer_order.dart';
import 'package:meet_my_app_buyer/services/order_service.dart';

/// Status groups for the My Orders filter.
enum OrderFilter {
  all('All'),
  newOrders('New'),
  accepted('Accepted'),
  shipped('Shipped'),
  delivered('Delivered'),
  closed('Cancelled / Rejected');

  const OrderFilter(this.label);
  final String label;

  bool matches(BuyerOrder o) => switch (this) {
        OrderFilter.all => true,
        OrderFilter.newOrders => o.status == OrderStatus.newOrder,
        OrderFilter.accepted => o.status == OrderStatus.accepted,
        OrderFilter.shipped => o.status == OrderStatus.shipped,
        OrderFilter.delivered => o.status == OrderStatus.delivered,
        OrderFilter.closed => o.status == OrderStatus.cancelled || o.status == OrderStatus.rejected,
      };
}

/// The signed-in buyer's orders (GET /buyer/orders), loaded page by page.
class OrderProvider extends ChangeNotifier {
  OrderProvider({OrderService? service}) : _service = service ?? OrderService();

  static const int pageSize = 30;

  final OrderService _service;
  final List<BuyerOrder> _orders = [];
  String? _userId;
  bool _loading = false;
  bool _loaded = false;
  bool _hasMore = true;
  String? _error;
  int _generation = 0;

  List<BuyerOrder> get orders => List.unmodifiable(_orders);
  bool get isLoading => _loading;
  bool get hasLoaded => _loaded;
  bool get hasMore => _hasMore;
  String? get error => _error;

  /// Called whenever the login changes; drops the previous user's orders.
  void setUser(String? userId) {
    if (userId == _userId) return;
    _userId = userId;
    _generation++;
    _orders.clear();
    _loaded = false;
    _hasMore = true;
    _error = null;
    _loading = false;
    notifyListeners();
  }

  /// Loads the first page if nothing is loaded yet.
  Future<void> ensureLoaded() async {
    if (!_loaded && !_loading && _userId != null) await refresh();
  }

  Future<void> refresh() async {
    if (_userId == null) return;
    _generation++;
    _hasMore = true;
    _loading = false;
    await _load(reset: true);
  }

  Future<void> loadMore() => _load(reset: false);

  Future<void> _load({required bool reset}) async {
    if (_userId == null || _loading || (!reset && !_hasMore)) return;
    final generation = _generation;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final page = await _service.listOrders(limit: pageSize, offset: reset ? 0 : _orders.length);
      if (generation != _generation) return;
      if (reset) _orders.clear();
      _orders.addAll(page.where((o) => !_orders.any((e) => e.id == o.id)));
      _hasMore = page.length == pageSize;
      _loaded = true;
    } catch (e) {
      if (generation != _generation) return;
      _error = e.toString();
    } finally {
      if (generation == _generation) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  /// Puts a fresher copy of an order (from detail or cancel) into the list.
  void upsert(BuyerOrder order) {
    final i = _orders.indexWhere((o) => o.id == order.id);
    if (i == -1) {
      _orders.insert(0, order);
    } else {
      _orders[i] = order;
    }
    notifyListeners();
  }

  Future<BuyerOrder> cancel(String orderId, {String? reason}) async {
    final order = await _service.cancelOrder(orderId, reason: reason);
    upsert(order);
    return order;
  }
}
