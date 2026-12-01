import 'package:flutter/material.dart';
import 'package:meet_my_app_buyer/core/format.dart';
import 'package:meet_my_app_buyer/models/chat.dart';
import 'package:meet_my_app_buyer/providers/chat_provider.dart';
import 'package:meet_my_app_buyer/screens/chat_screen.dart';
import 'package:meet_my_app_buyer/screens/product_detail_screen.dart' show StoreAvatar;
import 'package:meet_my_app_buyer/theme/app_theme.dart';
import 'package:meet_my_app_buyer/widgets/auth/login_required.dart';
import 'package:provider/provider.dart';

/// The buyer's chats with stores, most recent first. Updates live.
class MessagesScreen extends StatelessWidget {
  const MessagesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const LoginRequired(
      title: 'Messages',
      message: 'Log in to chat with sellers.',
      child: _MessagesView(),
    );
  }
}

class _MessagesView extends StatefulWidget {
  const _MessagesView();

  @override
  State<_MessagesView> createState() => _MessagesViewState();
}

class _MessagesViewState extends State<_MessagesView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ChatProvider>().refresh(quiet: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final chats = context.watch<ChatProvider>();
    final list = chats.conversations;

    return Scaffold(
      backgroundColor: AppTheme.softSurface,
      appBar: AppBar(
        backgroundColor: AppTheme.primaryGold,
        surfaceTintColor: AppTheme.primaryGold,
        titleSpacing: 16,
        title: const Text('Messages',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppTheme.textPrimary)),
      ),
      body: RefreshIndicator(
        onRefresh: () => context.read<ChatProvider>().refresh(),
        child: !chats.hasLoaded && chats.isLoading
            ? ListView(children: const [SizedBox(height: 200), Center(child: CircularProgressIndicator())])
            : list.isEmpty
                ? ListView(
                    padding: const EdgeInsets.all(32),
                    children: [
                      const SizedBox(height: 80),
                      Text(
                        chats.error ?? 'No messages yet.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Start a chat from a product, a store page or one of your orders.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 14, height: 1.5, color: Color(0xFF6B665E)),
                      ),
                    ],
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 2),
                    itemBuilder: (context, i) => _ConversationTile(conversation: list[i]),
                  ),
      ),
    );
  }
}

class _ConversationTile extends StatelessWidget {
  final Conversation conversation;
  const _ConversationTile({required this.conversation});

  @override
  Widget build(BuildContext context) {
    final c = conversation;
    final unread = c.unread > 0;
    return Material(
      color: Colors.white,
      child: InkWell(
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ChatScreen(conversation: c))),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Row(
            children: [
              StoreAvatar(name: c.other.name, logoUrl: c.other.logoUrl, size: 48),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(c.other.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: unread ? FontWeight.w800 : FontWeight.w700,
                                  color: AppTheme.textPrimary)),
                        ),
                        Text(timeAgo(c.lastMessageAt), style: const TextStyle(fontSize: 12, color: Color(0xFF6B665E))),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            c.lastMessagePreview ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: unread ? FontWeight.w700 : FontWeight.normal,
                              color: unread ? AppTheme.textPrimary : const Color(0xFF6B665E),
                            ),
                          ),
                        ),
                        if (unread)
                          Container(
                            margin: const EdgeInsets.only(left: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(color: AppTheme.tierHighlight, borderRadius: BorderRadius.circular(10)),
                            child: Text('${c.unread}',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppTheme.textPrimary)),
                          ),
                      ],
                    ),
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
