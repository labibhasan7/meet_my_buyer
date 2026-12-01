import 'package:flutter/material.dart';
import 'package:meet_my_app_buyer/core/format.dart';
import 'package:meet_my_app_buyer/models/app_notification.dart';
import 'package:meet_my_app_buyer/models/post.dart';
import 'package:meet_my_app_buyer/providers/notification_provider.dart';
import 'package:meet_my_app_buyer/screens/auth/login_screen.dart';
import 'package:meet_my_app_buyer/screens/chat_screen.dart';
import 'package:meet_my_app_buyer/screens/order_detail_screen.dart';
import 'package:meet_my_app_buyer/screens/post_comments_screen.dart';
import 'package:meet_my_app_buyer/services/chat_service.dart';
import 'package:meet_my_app_buyer/services/post_service.dart';
import 'package:meet_my_app_buyer/theme/app_theme.dart';
import 'package:meet_my_app_buyer/widgets/auth/login_required.dart';
import 'package:meet_my_app_buyer/widgets/discover/feed_post_card.dart';
import 'package:provider/provider.dart';

const Color _muted = Color(0xFF6B665E);

/// Bell with the unread count; opens the notifications (asks for login).
class NotificationBell extends StatelessWidget {
  final Color background;
  const NotificationBell({super.key, this.background = AppTheme.softSurface});

  @override
  Widget build(BuildContext context) {
    final count = context.select<NotificationProvider, int>((n) => n.unreadCount);
    return Material(
      color: background,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () async {
          final ok = await requireLogin(context, reason: 'Log in to see your notifications.');
          if (!ok || !context.mounted) return;
          Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NotificationsScreen()));
        },
        child: SizedBox(
          width: 40,
          height: 40,
          child: Center(
            child: Badge(
              isLabelVisible: count > 0,
              label: Text(count > 99 ? '99+' : '$count'),
              child: const Icon(Icons.notifications_none_rounded, size: 22, color: AppTheme.textPrimary,
                  semanticLabel: 'Notifications'),
            ),
          ),
        ),
      ),
    );
  }
}

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const LoginRequired(
      title: 'Notifications',
      message: 'Log in to see your notifications.',
      child: _NotificationsView(),
    );
  }
}

class _NotificationsView extends StatefulWidget {
  const _NotificationsView();

  @override
  State<_NotificationsView> createState() => _NotificationsViewState();
}

class _NotificationsViewState extends State<_NotificationsView> {
  bool _opening = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<NotificationProvider>().refresh(quiet: true);
    });
  }

  Future<void> _open(AppNotification n) async {
    if (_opening) return;
    context.read<NotificationProvider>().markRead(n);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _opening = true);
    try {
      if (n.orderId != null) {
        navigator.push(MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: n.orderId!)));
      } else if (n.conversationId != null) {
        final conv = await ChatService().get(n.conversationId!);
        navigator.push(MaterialPageRoute(builder: (_) => ChatScreen(conversation: conv)));
      } else if (n.postId != null) {
        final post = await PostService().getPost(n.postId!);
        if (n.type == 'new_post') {
          navigator.push(MaterialPageRoute(builder: (_) => _PostScreen(post: post)));
        } else {
          navigator.push(MaterialPageRoute(builder: (_) => PostCommentsScreen(post: post)));
        }
      }
    } catch (e) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NotificationProvider>();
    final items = provider.items;
    return Scaffold(
      backgroundColor: AppTheme.softSurface,
      appBar: AppBar(
        backgroundColor: AppTheme.primaryGold,
        surfaceTintColor: AppTheme.primaryGold,
        title: const Text('Notifications', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        actions: [
          if (provider.unreadCount > 0)
            TextButton(
              onPressed: provider.markAllRead,
              style: TextButton.styleFrom(foregroundColor: AppTheme.priceText),
              child: const Text('Mark all read', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          const SizedBox(width: 4),
        ],
        bottom: _opening
            ? const PreferredSize(preferredSize: Size.fromHeight(2), child: LinearProgressIndicator(minHeight: 2))
            : null,
      ),
      body: RefreshIndicator(
        onRefresh: () => context.read<NotificationProvider>().refresh(),
        child: !provider.hasLoaded && provider.isLoading
            ? ListView(children: const [SizedBox(height: 200), Center(child: CircularProgressIndicator())])
            : items.isEmpty
                ? ListView(
                    padding: const EdgeInsets.all(32),
                    children: [
                      const SizedBox(height: 80),
                      Text(
                        provider.error ?? 'No notifications yet.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Order updates, messages from sellers and replies to your comments will appear here.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 14, height: 1.5, color: _muted),
                      ),
                    ],
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 2),
                    itemBuilder: (context, i) => _Tile(notification: items[i], onTap: () => _open(items[i])),
                  ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  final AppNotification notification;
  final VoidCallback onTap;
  const _Tile({required this.notification, required this.onTap});

  static String _kind(String type) => switch (type) {
        'order_status' => 'Order',
        'message' => 'Message',
        'comment_reply' => 'Reply',
        'comment_like' => 'Like',
        'new_post' => 'New post',
        _ => 'Update',
      };

  @override
  Widget build(BuildContext context) {
    final n = notification;
    return Material(
      color: n.isRead ? Colors.white : AppTheme.priceSurface,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 8,
                height: 8,
                margin: const EdgeInsets.only(top: 6, right: 10),
                decoration: BoxDecoration(
                  color: n.isRead ? Colors.transparent : AppTheme.secondaryGold,
                  shape: BoxShape.circle,
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      n.title,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: n.isRead ? FontWeight.w600 : FontWeight.w800,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    if (n.body != null) ...[
                      const SizedBox(height: 2),
                      Text(n.body!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13.5, height: 1.4, color: Color(0xFF3C3A36))),
                    ],
                    const SizedBox(height: 4),
                    Text('${_kind(n.type)} · ${timeAgo(n.createdAt)}',
                        style: const TextStyle(fontSize: 12, color: _muted)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A single post (from a "new post" notification).
class _PostScreen extends StatelessWidget {
  final Post post;
  const _PostScreen({required this.post});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.softSurface,
      appBar: AppBar(
        backgroundColor: AppTheme.primaryGold,
        surfaceTintColor: AppTheme.primaryGold,
        title: const Text('Post', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
      ),
      body: ListView(padding: const EdgeInsets.only(top: 8), children: [FeedPostCard(post: post)]),
    );
  }
}
