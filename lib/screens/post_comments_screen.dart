import 'package:flutter/material.dart';
import 'package:meet_my_app_buyer/core/format.dart';
import 'package:meet_my_app_buyer/models/post.dart';
import 'package:meet_my_app_buyer/screens/product_detail_screen.dart' show StoreAvatar;
import 'package:meet_my_app_buyer/services/post_service.dart';
import 'package:meet_my_app_buyer/theme/app_theme.dart';

const Color _muted = Color(0xFF6B665E);

/// Facebook-style comments on a post: Like and Reply on every comment,
/// replies grouped under their comment ("View N replies"). Replying to a
/// reply stays in the same thread with "@name" in front. Pops with the
/// total number of comments (including replies).
class PostCommentsScreen extends StatefulWidget {
  final Post post;
  const PostCommentsScreen({super.key, required this.post});

  @override
  State<PostCommentsScreen> createState() => _PostCommentsScreenState();
}

/// A top-level comment and its (loaded) replies.
class _Thread {
  PostComment comment;
  List<PostComment>? replies;
  bool open = false;
  bool loading = false;
  _Thread(this.comment);

  int get replyCount => replies?.length ?? comment.replyCount;
}

class _PostCommentsScreenState extends State<PostCommentsScreen> {
  final _service = PostService();
  final _input = TextEditingController();
  final _focus = FocusNode();
  List<_Thread>? _threads;
  String? _error;
  bool _sending = false;

  /// The thread being replied to, and who (for the "Replying to" bar).
  _Thread? _replyThread;
  String? _replyToName;

  int get _total => (_threads ?? []).fold(0, (n, t) => n + 1 + t.replyCount);

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final list = await _service.listComments(widget.post.id);
      if (mounted) setState(() => _threads = list.map(_Thread.new).toList());
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  Future<void> _openReplies(_Thread t) async {
    if (t.loading) return;
    setState(() {
      t.open = true;
      t.loading = t.replies == null;
    });
    if (t.replies != null) return;
    try {
      final replies = await _service.listReplies(widget.post.id, t.comment.id);
      if (mounted) setState(() => t.replies = replies);
    } catch (e) {
      if (mounted) _snack(e.toString());
    } finally {
      if (mounted) setState(() => t.loading = false);
    }
  }

  void _startReply(_Thread t, PostComment target) {
    final isReplyToReply = target.id != t.comment.id;
    setState(() {
      _replyThread = t;
      _replyToName = target.isMine ? 'yourself' : target.authorName;
    });
    if (t.replies == null) _openReplies(t);
    // Facebook style: replying to a reply mentions its author.
    if (isReplyToReply && !target.isMine) {
      final mention = '@${target.authorName} ';
      if (!_input.text.startsWith(mention)) {
        _input.text = mention + _input.text;
        _input.selection = TextSelection.collapsed(offset: _input.text.length);
      }
    }
    _focus.requestFocus();
  }

  void _cancelReply() => setState(() {
        _replyThread = null;
        _replyToName = null;
      });

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _sending) return;
    final thread = _replyThread;
    setState(() => _sending = true);
    try {
      final c = await _service.addComment(widget.post.id, text, parentId: thread?.comment.id);
      if (!mounted) return;
      _input.clear();
      setState(() {
        if (thread != null) {
          (thread.replies ??= []).add(c);
          thread.open = true;
          thread.comment = thread.comment.copyWith(replyCount: thread.replies!.length);
        } else {
          (_threads ??= []).add(_Thread(c));
        }
        _replyThread = null;
        _replyToName = null;
      });
    } catch (e) {
      if (mounted) _snack(e.toString());
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _toggleLike(PostComment c, void Function(PostComment) update) async {
    final want = !c.isLiked;
    // Optimistic; the server's count replaces it.
    update(c.copyWith(isLiked: want, likeCount: (c.likeCount + (want ? 1 : -1)).clamp(0, 1 << 30)));
    try {
      final (count, liked) = await _service.setCommentLiked(widget.post.id, c.id, want);
      if (mounted) update(c.copyWith(isLiked: liked, likeCount: count));
    } catch (e) {
      if (mounted) {
        update(c);
        _snack(e.toString());
      }
    }
  }

  Future<void> _delete(PostComment c, _Thread thread) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(c.id == thread.comment.id ? 'Delete this comment and its replies?' : 'Delete this reply?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Keep')),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: const Color(0xFFB3261E)),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await _service.deleteComment(widget.post.id, c.id);
      if (!mounted) return;
      setState(() {
        if (c.id == thread.comment.id) {
          _threads?.remove(thread);
        } else {
          thread.replies?.removeWhere((r) => r.id == c.id);
          thread.comment = thread.comment.copyWith(replyCount: thread.replies?.length ?? 0);
        }
      });
    } catch (e) {
      if (mounted) _snack(e.toString());
    }
  }

  void _snack(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) {
    final threads = _threads;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(threads == null ? widget.post.commentCount : _total);
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: AppTheme.primaryGold,
          surfaceTintColor: AppTheme.primaryGold,
          title: const Text('Comments', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        ),
        body: Column(
          children: [
            Expanded(
              child: threads == null
                  ? Center(
                      child: _error == null
                          ? const CircularProgressIndicator()
                          : Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(_error!, textAlign: TextAlign.center),
                                const SizedBox(height: 12),
                                OutlinedButton(onPressed: _load, child: const Text('Try again')),
                              ],
                            ),
                    )
                  : threads.isEmpty
                      ? const Center(
                          child: Text('No comments yet. Ask the seller a question.', style: TextStyle(color: _muted)),
                        )
                      : RefreshIndicator(
                          onRefresh: _load,
                          child: ListView(
                            padding: const EdgeInsets.fromLTRB(12, 10, 12, 16),
                            children: [for (final t in threads) _buildThread(t)],
                          ),
                        ),
            ),
            if (_replyToName != null)
              Container(
                color: AppTheme.softSurface,
                padding: const EdgeInsets.fromLTRB(16, 6, 4, 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text.rich(TextSpan(
                        text: 'Replying to ',
                        style: const TextStyle(fontSize: 13, color: _muted),
                        children: [
                          TextSpan(
                            text: _replyToName,
                            style: const TextStyle(fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                          ),
                        ],
                      )),
                    ),
                    TextButton(onPressed: _cancelReply, child: const Text('Cancel')),
                  ],
                ),
              ),
            SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppTheme.hairline))),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _input,
                        focusNode: _focus,
                        maxLength: 1000,
                        minLines: 1,
                        maxLines: 4,
                        decoration: InputDecoration(
                          hintText: _replyToName == null ? 'Write a comment' : 'Write a reply',
                          counterText: '',
                          isDense: true,
                          filled: true,
                          fillColor: AppTheme.softSurface,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    TextButton(
                      onPressed: _sending ? null : _send,
                      style: TextButton.styleFrom(foregroundColor: AppTheme.priceText),
                      child: _sending
                          ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Text('Send', style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildThread(_Thread t) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CommentRow(
            comment: t.comment,
            isPostAuthor: t.comment.authorId == widget.post.sellerId,
            avatarSize: 38,
            onLike: () => _toggleLike(t.comment, (c) => setState(() => t.comment = c)),
            onReply: () => _startReply(t, t.comment),
            onDelete: t.comment.canDelete ? () => _delete(t.comment, t) : null,
          ),
          Padding(
            padding: const EdgeInsets.only(left: 48),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (t.open && t.replies != null)
                  for (var i = 0; i < t.replies!.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: _CommentRow(
                        comment: t.replies![i],
                        isPostAuthor: t.replies![i].authorId == widget.post.sellerId,
                        avatarSize: 28,
                        onLike: () => _toggleLike(t.replies![i], (c) {
                          final idx = t.replies!.indexWhere((r) => r.id == c.id);
                          if (idx >= 0) setState(() => t.replies![idx] = c);
                        }),
                        onReply: () => _startReply(t, t.replies![i]),
                        onDelete: t.replies![i].canDelete ? () => _delete(t.replies![i], t) : null,
                      ),
                    ),
                if (t.loading)
                  const Padding(
                    padding: EdgeInsets.all(8),
                    child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                  )
                else if (!t.open && t.replyCount > 0)
                  TextButton(
                    onPressed: () => _openReplies(t),
                    style: TextButton.styleFrom(foregroundColor: AppTheme.textPrimary, padding: EdgeInsets.zero),
                    child: Text(
                      t.replyCount == 1 ? 'View 1 reply' : 'View ${t.replyCount} replies',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CommentRow extends StatelessWidget {
  final PostComment comment;
  final bool isPostAuthor;
  final double avatarSize;
  final VoidCallback onLike;
  final VoidCallback onReply;
  final VoidCallback? onDelete;

  const _CommentRow({
    required this.comment,
    required this.isPostAuthor,
    required this.avatarSize,
    required this.onLike,
    required this.onReply,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final c = comment;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StoreAvatar(name: c.authorName, logoUrl: c.authorLogoUrl, size: avatarSize),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onLongPress: onDelete,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 9),
                  decoration: BoxDecoration(color: AppTheme.softSurface, borderRadius: BorderRadius.circular(16)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text.rich(TextSpan(
                        text: c.isMine ? 'You' : c.authorName,
                        style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                        children: [
                          if (isPostAuthor)
                            const TextSpan(
                              text: '  Seller',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.priceText),
                            ),
                        ],
                      )),
                      const SizedBox(height: 2),
                      Text(c.body, style: const TextStyle(fontSize: 14, height: 1.4, color: AppTheme.textPrimary)),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(left: 10, top: 4),
                child: Row(
                  children: [
                    Text(timeAgo(c.createdAt), style: const TextStyle(fontSize: 12, color: _muted)),
                    const SizedBox(width: 14),
                    _Action(label: 'Like', active: c.isLiked, onTap: onLike),
                    const SizedBox(width: 14),
                    _Action(label: 'Reply', onTap: onReply),
                    if (onDelete != null) ...[
                      const SizedBox(width: 14),
                      _Action(label: 'Delete', onTap: onDelete!),
                    ],
                    const Spacer(),
                    if (c.likeCount > 0)
                      Text(
                        c.likeCount == 1 ? '1 like' : '${c.likeCount} likes',
                        style: const TextStyle(fontSize: 12, color: _muted),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Action extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _Action({required this.label, required this.onTap, this.active = false});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            color: active ? AppTheme.priceText : _muted,
          ),
        ),
      ),
    );
  }
}
