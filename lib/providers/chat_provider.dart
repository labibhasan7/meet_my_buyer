import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:meet_my_app_buyer/models/chat.dart';
import 'package:meet_my_app_buyer/services/chat_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// The buyer's conversations and unread count. Updates live: Supabase
/// Realtime tells us when any of the buyer's conversations changes (new
/// message, read), and we re-read the list from the backend. A slow
/// background refresh covers dropped connections.
class ChatProvider extends ChangeNotifier {
  ChatProvider({ChatService? service}) : _service = service ?? ChatService();

  final ChatService _service;
  String? _userId;
  RealtimeChannel? _channel;
  Timer? _debounce;
  Timer? _fallback;

  List<Conversation> _conversations = [];
  int _unread = 0;
  bool _loading = false;
  bool _loaded = false;
  String? _error;

  List<Conversation> get conversations => List.unmodifiable(_conversations);
  int get unreadCount => _unread;
  bool get isLoading => _loading;
  bool get hasLoaded => _loaded;
  String? get error => _error;

  /// The conversation open on screen; its unread count is cleared as
  /// messages arrive.
  String? openConversationId;

  void setUser(String? userId) {
    if (userId == _userId) return;
    _userId = userId;
    _stopLive();
    _conversations = [];
    _unread = 0;
    _loaded = false;
    _error = null;
    notifyListeners();
    if (userId != null) {
      refresh();
      _startLive(userId);
    }
  }

  void _startLive(String userId) {
    final client = Supabase.instance.client;
    _channel = client
        .channel('buyer-conversations-$userId')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'conversations',
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'buyer_user_id', value: userId),
          callback: (_) => _scheduleRefresh(),
        )
        .subscribe();
    _fallback = Timer.periodic(const Duration(seconds: 30), (_) => refresh(quiet: true));
  }

  void _stopLive() {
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
      final list = await _service.list();
      if (_userId != userId) return;
      _conversations = list;
      _unread = list.fold(0, (n, c) => n + (c.id == openConversationId ? 0 : c.unread));
      _loaded = true;
      _error = null;
    } catch (e) {
      // Before the chat migration, or offline: keep what we have.
      if (!quiet) _error = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _stopLive();
    super.dispose();
  }
}
