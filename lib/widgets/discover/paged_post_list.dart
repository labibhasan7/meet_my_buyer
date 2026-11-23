import 'package:flutter/material.dart';
import 'package:meet_my_app_buyer/models/post.dart';
import 'package:meet_my_app_buyer/services/post_service.dart';
import 'package:meet_my_app_buyer/widgets/discover/feed_post_card.dart';

typedef PostPageLoader = Future<List<Post>> Function(int offset, int limit);

/// Scrollable list of posts that loads the next page near the end, with
/// pull-to-refresh. [header] slivers scroll above the posts.
class PagedPostList extends StatefulWidget {
  final PostPageLoader loader;
  final List<Widget> header;
  final String emptyMessage;
  final bool linkToStore;

  const PagedPostList({
    super.key,
    required this.loader,
    this.header = const [],
    this.emptyMessage = 'No posts yet.',
    this.linkToStore = true,
  });

  @override
  State<PagedPostList> createState() => _PagedPostListState();
}

class _PagedPostListState extends State<PagedPostList> {
  static const int _pageSize = PostService.pageSize;

  final List<Post> _items = [];
  bool _loading = false;
  bool _hasMore = true;
  String? _error;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _loadMore();
  }

  Future<void> _refresh() async {
    _generation++;
    setState(() {
      _items.clear();
      _hasMore = true;
      _error = null;
      _loading = false;
    });
    await _loadMore();
  }

  Future<void> _loadMore() async {
    if (_loading || !_hasMore) return;
    final generation = _generation;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await widget.loader(_items.length, _pageSize);
      if (!mounted || generation != _generation) return;
      setState(() {
        _items.addAll(page.where((p) => !_items.any((e) => e.id == p.id)));
        _hasMore = page.length == _pageSize;
      });
    } catch (e) {
      if (mounted && generation == _generation) setState(() => _error = e.toString());
    } finally {
      if (mounted && generation == _generation) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _refresh,
      child: NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n.metrics.extentAfter < 800) _loadMore();
          return false;
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            ...widget.header,
            SliverList.builder(
              itemCount: _items.length,
              itemBuilder: (_, i) =>
                  FeedPostCard(key: ValueKey(_items[i].id), post: _items[i], linkToStore: widget.linkToStore),
            ),
            SliverToBoxAdapter(child: _footer()),
          ],
        ),
      ),
    );
  }

  Widget _footer() {
    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF5F6368))),
            const SizedBox(height: 8),
            OutlinedButton(onPressed: _loadMore, child: const Text('Try again')),
          ],
        ),
      );
    }
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.5))),
      );
    }
    if (_items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
        child: Text(widget.emptyMessage,
            textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF5F6368), fontSize: 14)),
      );
    }
    return const SizedBox(height: 24);
  }
}
