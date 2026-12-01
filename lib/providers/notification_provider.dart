import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:meet_my_app_buyer/models/app_notification.dart';
import 'package:meet_my_app_buyer/services/notification_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// The buyer's notifications and unread count, updated live through
/// Supabase Realtime (with a slow background refresh as a fallback).
class NotificationProvider extends ChangeNotifier {
  NotificationProvider({NotificationService? service}) : _service = service ?? NotificationService();

  final NotificationService _service;
  String? _userId;
  RealtimeChannel? _channel;
  Timer? _debounce;
  Timer? _fallback;

  List<AppNotification> _items = [];
  int _unread = 0;
  bool _loading = false;
  bool _loaded = false;
  String? _error;

  List<AppNotification> get items => List.unmodifiable(_items);
  int get unreadCount => _unread;
  bool get isLoading => _loading;
  bool get hasLoaded => _loaded;
  String? get error => _error;

  void setUser(String? userId) {
    if (userId == _userId) return;
    _userId = userId;
    _stop();
    _items = [];
    _unread = 0;
    _loaded = false;
    _error = null;
    notifyListeners();
    if (userId == null) return;
    refresh();
    _channel = Supabase.instance.client
        .channel('buyer-notifications-$userId')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'notifications',
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'user_id', value: userId),
          callback: (payload) {
            // Seller-app notifications of the same account aren't ours.
            final audience = payload.newRecord['audience'] ?? payload.oldRecord['audience'];
            if (audience == null || audience == 'buyer') _scheduleRefresh();
          },
        )
        .subscribe();
    _fallback = Timer.periodic(const Duration(seconds: 60), (_) => refresh(quiet: true));
  }

  void _stop() {
    _debounce?.cancel();
    _fallback?.cancel();
    final channel = _channel;
    _channel = null;
    if (channel != null) Supabase.instance.client.removeChannel(channel);
  }

  void _scheduleRefresh() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () => refresh(quiet: true));
  }

  Future<void> refresh({bool quiet = false}) async {
    final userId = _userId;
    if (userId == null || _loading) return;
    _loading = true;
    if (!quiet) {
      _error = null;
      notifyListeners();
    }
    try {
      final results = await Future.wait([_service.list(), _service.unreadCount()]);
      if (_userId != userId) return;
      _items = results[0] as List<AppNotification>;
      _unread = results[1] as int;
      _loaded = true;
      _error = null;
    } catch (e) {
      // Before the notifications migration, or offline.
      if (!quiet) _error = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> markRead(AppNotification n) async {
    if (n.isRead) return;
    _items = [for (final i in _items) i.id == n.id ? i.read() : i];
    if (_unread > 0) _unread--;
    notifyListeners();
    try {
      await _service.markRead(n.id);
    } catch (_) {}
  }

  Future<void> markAllRead() async {
    if (_unread == 0) return;
    _items = [for (final i in _items) i.read()];
    _unread = 0;
    notifyListeners();
    try {
      await _service.markAllRead();
    } catch (_) {
      refresh(quiet: true);
    }
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }
}
