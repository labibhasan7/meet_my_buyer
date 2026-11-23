import 'package:flutter/material.dart';
import 'package:meet_my_app_buyer/core/format.dart';
import 'package:meet_my_app_buyer/models/post.dart';
import 'package:meet_my_app_buyer/screens/product_detail_screen.dart' show StoreAvatar;
import 'package:meet_my_app_buyer/services/post_service.dart';
import 'package:meet_my_app_buyer/theme/app_theme.dart';

/// Comments on one post. Pops with the latest comment count.
class PostCommentsScreen extends StatefulWidget {
  final Post post;
  const PostCommentsScreen({super.key, required this.post});

  @override
  State<PostCommentsScreen> createState() => _PostCommentsScreenState();
}

class _PostCommentsScreenState extends State<PostCommentsScreen> {
  final _service = PostService();
  final _input = TextEditingController();
  List<PostComment>? _comments;
  String? _error;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final list = await _service.listComments(widget.post.id);
      if (mounted) setState(() => _comments = list);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      final c = await _service.addComment(widget.post.id, text);
      if (!mounted) return;
      _input.clear();
      setState(() => _comments = [...?_comments, c]);
    } catch (e) {
      if (mounted) _snack(e.toString());
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _delete(PostComment c) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this comment?'),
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
      if (mounted) setState(() => _comments = _comments?.where((e) => e.id != c.id).toList());
    } catch (e) {
      if (mounted) _snack(e.toString());
    }
  }

  void _snack(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) {
    final comments = _comments;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(comments?.length ?? widget.post.commentCount);
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          title: const Text('Comments', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        ),
        body: Column(
          children: [
            Expanded(
              child: comments == null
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
                  : comments.isEmpty
                      ? const Center(
                          child: Text('No comments yet. Ask the seller a question.',
                              style: TextStyle(color: Color(0xFF5F6368))),
                        )
                      : RefreshIndicator(
                          onRefresh: _load,
                          child: ListView.separated(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            itemCount: comments.length,
                            separatorBuilder: (_, _) => const Divider(height: 1, indent: 64),
                            itemBuilder: (_, i) => _CommentTile(
                              comment: comments[i],
                              isPostAuthor: comments[i].authorId == widget.post.sellerId,
                              onDelete: comments[i].canDelete ? () => _delete(comments[i]) : null,
                            ),
                          ),
                        ),
            ),
            SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                decoration: const BoxDecoration(border: Border(top: BorderSide(color: Color(0xFFE8EAED)))),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _input,
                        maxLength: 1000,
                        minLines: 1,
                        maxLines: 4,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _send(),
                        decoration: InputDecoration(
                          hintText: 'Write a comment',
                          counterText: '',
                          isDense: true,
                          filled: true,
                          fillColor: const Color(0xFFF1F3F4),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(20),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    TextButton(
                      onPressed: _sending ? null : _send,
                      style: TextButton.styleFrom(foregroundColor: AppTheme.secondaryGold),
                      child: _sending
                          ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Text('Send', style: TextStyle(fontWeight: FontWeight.w700)),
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
}

class _CommentTile extends StatelessWidget {
  final PostComment comment;
  final bool isPostAuthor;
  final VoidCallback? onDelete;
  const _CommentTile({required this.comment, required this.isPostAuthor, this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StoreAvatar(name: comment.authorName, logoUrl: comment.authorLogoUrl, size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    text: comment.isMine ? 'You' : comment.authorName,
                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                    children: [
                      if (isPostAuthor)
                        const TextSpan(
                          text: '  Seller',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.secondaryGold),
                        ),
                      TextSpan(
                        text: '  ${timeAgo(comment.createdAt)}',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.normal, color: Color(0xFF80868B)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 2),
                Text(comment.body, style: const TextStyle(fontSize: 14, height: 1.45)),
              ],
            ),
          ),
          if (onDelete != null)
            IconButton(
              tooltip: 'Delete comment',
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline, size: 18, color: Color(0xFF80868B)),
            ),
        ],
      ),
    );
  }
}
