import 'package:flutter/material.dart';
import 'package:meet_my_app_buyer/models/store.dart';
import 'package:meet_my_app_buyer/screens/auth/login_screen.dart';
import 'package:meet_my_app_buyer/screens/product_detail_screen.dart' show StoreAvatar;
import 'package:meet_my_app_buyer/screens/store_screen.dart';
import 'package:meet_my_app_buyer/services/catalog_service.dart';
import 'package:meet_my_app_buyer/theme/app_theme.dart';

/// Stores of one kind (Home's Manufacturers / Wholesalers tabs), loaded page
/// by page, with pull-to-refresh. [header] slivers scroll above the list.
class PagedStoreList extends StatefulWidget {
  final StoreKind kind;
  final List<Widget> header;

  /// Nearby and interest-matching stores first (logged-in buyers).
  final bool forYou;

  const PagedStoreList({super.key, required this.kind, this.header = const [], this.forYou = false});

  @override
  State<PagedStoreList> createState() => _PagedStoreListState();
}

class _PagedStoreListState extends State<PagedStoreList> {
  static const int _pageSize = CatalogService.pageSize;

  final _catalog = CatalogService();
  final List<Store> _items = [];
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
      final page = await _catalog.listStores(widget.kind, offset: _items.length, limit: _pageSize, forYou: widget.forYou);
      if (!mounted || generation != _generation) return;
      setState(() {
        _items.addAll(page.where((s) => !_items.any((e) => e.id == s.id)));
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
          if (n.metrics.extentAfter < 600) _loadMore();
          return false;
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            ...widget.header,
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              sliver: SliverList.builder(
                itemCount: _items.length,
                itemBuilder: (_, i) => StoreCard(store: _items[i]),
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
          'No ${widget.kind.label.toLowerCase()} yet.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Color(0xFF5F6368), fontSize: 14),
        ),
      );
    }
    return const SizedBox(height: 24);
  }
}

/// One store in a list: logo, name, type, location, categories, products.
class StoreCard extends StatelessWidget {
  final Store store;
  const StoreCard({super.key, required this.store});

  Future<void> _open(BuildContext context) async {
    final ok = await requireLogin(context, reason: 'Log in to view this store.');
    if (!ok || !context.mounted) return;
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => StoreScreen(sellerId: store.id)));
  }

  @override
  Widget build(BuildContext context) {
    final details = [
      if (store.businessType != null) store.businessType!,
      if (store.yearEstablished != null) 'Since ${store.yearEstablished}',
      if (store.productCount != null)
        store.productCount == 1 ? '1 product' : '${store.productCount} products',
    ].join('  ·  ');

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _open(context),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE8EAED)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StoreAvatar(name: store.displayName, logoUrl: store.logoUrl, size: 52),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              store.displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                            ),
                          ),
                          if (store.isVerified) ...[
                            const SizedBox(width: 6),
                            const Text('Verified',
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF137333))),
                          ],
                        ],
                      ),
                      if (details.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(details, style: const TextStyle(fontSize: 12.5, color: Color(0xFF5F6368))),
                        ),
                      if (store.address != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(store.address!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12.5, color: Color(0xFF5F6368))),
                        ),
                      if (store.mainCategories.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final c in store.mainCategories.take(3))
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF1F3F4),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(c, style: const TextStyle(fontSize: 11.5)),
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: Color(0xFF80868B)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
