import 'package:flutter/material.dart';
import 'package:meet_my_app_buyer/models/product.dart';
import 'package:meet_my_app_buyer/services/catalog_service.dart';
import 'package:meet_my_app_buyer/widgets/catalog/product_card.dart';

typedef ProductPageLoader = Future<List<Product>> Function(int offset, int limit);

/// Scrollable product grid that loads the next page as the buyer nears the
/// end, with pull-to-refresh. [header] slivers scroll above the grid.
class PagedProductGrid extends StatefulWidget {
  final ProductPageLoader loader;

  /// Slivers shown above the grid (headers, filters...).
  final List<Widget> header;

  final String emptyMessage;
  final bool showSeller;

  const PagedProductGrid({
    super.key,
    required this.loader,
    this.header = const [],
    this.emptyMessage = 'No products found.',
    this.showSeller = true,
  });

  @override
  State<PagedProductGrid> createState() => PagedProductGridState();
}

class PagedProductGridState extends State<PagedProductGrid> {
  static const int _pageSize = CatalogService.pageSize;

  final List<Product> _items = [];
  bool _loading = false;
  bool _hasMore = true;
  String? _error;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _loadMore();
  }

  @override
  void didUpdateWidget(covariant PagedProductGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.loader != widget.loader) refresh();
  }

  /// Reloads from the first page.
  Future<void> refresh() async {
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
      if (!mounted || generation != _generation) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted && generation == _generation) setState(() => _loading = false);
    }
  }

  bool _onScroll(ScrollNotification n) {
    if (n.metrics.extentAfter < 600) _loadMore();
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: refresh,
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            ...widget.header,
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 220,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.58,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, i) => ProductCard(product: _items[i], showSeller: widget.showSeller),
                  childCount: _items.length,
                ),
              ),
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
        child: Text(
          widget.emptyMessage,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Color(0xFF5F6368), fontSize: 14),
        ),
      );
    }
    return const SizedBox(height: 24);
  }
}
