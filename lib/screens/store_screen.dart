import 'package:flutter/material.dart';
import 'package:meet_my_app_buyer/screens/chat_screen.dart';
import 'package:flutter/services.dart';
import 'package:meet_my_app_buyer/models/store.dart';
import 'package:meet_my_app_buyer/screens/product_detail_screen.dart' show StoreAvatar;
import 'package:meet_my_app_buyer/services/catalog_service.dart';
import 'package:meet_my_app_buyer/services/post_service.dart';
import 'package:meet_my_app_buyer/theme/app_theme.dart';
import 'package:meet_my_app_buyer/widgets/auth/login_required.dart';
import 'package:meet_my_app_buyer/widgets/catalog/cart_button.dart';
import 'package:meet_my_app_buyer/widgets/catalog/network_image_box.dart';
import 'package:meet_my_app_buyer/widgets/catalog/paged_product_grid.dart';
import 'package:meet_my_app_buyer/widgets/discover/paged_post_list.dart';

/// A seller's public store page: profile and active products. Needs login.
class StoreScreen extends StatelessWidget {
  final String sellerId;
  const StoreScreen({super.key, required this.sellerId});

  @override
  Widget build(BuildContext context) {
    return LoginRequired(
      title: 'Store',
      message: 'Log in to view this store.',
      child: _StoreView(sellerId: sellerId),
    );
  }
}

class _StoreView extends StatefulWidget {
  final String sellerId;
  const _StoreView({required this.sellerId});

  @override
  State<_StoreView> createState() => _StoreViewState();
}

class _StoreViewState extends State<_StoreView> {
  final _catalog = CatalogService();
  final _posts = PostService();
  late Future<Store> _future;
  bool _showPosts = false;

  @override
  void initState() {
    super.initState();
    _future = _catalog.getStore(widget.sellerId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: AppTheme.primaryGold,
        surfaceTintColor: AppTheme.primaryGold,
        title: FutureBuilder<Store>(
          future: _future,
          builder: (_, snap) => Text(
            snap.data?.displayName ?? 'Store',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
        ),
        actions: const [CartButton(), SizedBox(width: 4)],
      ),
      body: FutureBuilder<Store>(
        future: _future,
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(snap.error.toString(), textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: () => setState(() => _future = _catalog.getStore(widget.sellerId)),
                      child: const Text('Try again'),
                    ),
                  ],
                ),
              ),
            );
          }
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final store = snap.data!;
          final header = [
            SliverToBoxAdapter(child: _StoreHeader(store: store)),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                child: SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('Products')),
                    ButtonSegment(value: true, label: Text('Posts')),
                  ],
                  selected: {_showPosts},
                  showSelectedIcon: false,
                  onSelectionChanged: (s) => setState(() => _showPosts = s.first),
                ),
              ),
            ),
          ];
          if (_showPosts) {
            return PagedPostList(
              key: const ValueKey('posts'),
              linkToStore: false,
              emptyMessage: 'This store has not posted yet.',
              loader: (offset, limit) => _posts.listPosts(sellerId: store.id, offset: offset, limit: limit),
              header: header,
            );
          }
          return PagedProductGrid(
            key: const ValueKey('products'),
            showSeller: false,
            emptyMessage: 'This store has no products yet.',
            loader: (offset, limit) => _catalog.listProducts(sellerId: store.id, offset: offset, limit: limit),
            header: header,
          );
        },
      ),
    );
  }
}

class _StoreHeader extends StatelessWidget {
  final Store store;
  const _StoreHeader({required this.store});

  @override
  Widget build(BuildContext context) {
    final facts = <(String, String)>[
      if (store.businessType != null) ('Business type', store.businessType!),
      if (store.yearEstablished != null) ('Established', '${store.yearEstablished}'),
      if (store.address != null) ('Address', store.address!),
      if (store.createdAt != null) ('On MeetMyProduct since', '${store.createdAt!.year}'),
    ];

    return Container(
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (store.coverUrl != null)
            AspectRatio(aspectRatio: 3, child: NetworkImageBox(url: store.coverUrl)),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    StoreAvatar(name: store.displayName, logoUrl: store.logoUrl, size: 56),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(store.displayName,
                              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 2),
                          Text(
                            store.isVerified ? 'Verified seller' : 'Seller',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: store.isVerified ? FontWeight.w600 : FontWeight.normal,
                              color: store.isVerified ? const Color(0xFF137333) : const Color(0xFF5F6368),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton.icon(
                    onPressed: () => openChatWithStore(context, sellerId: store.id),
                    icon: const Icon(Icons.chat_bubble_outline, size: 18),
                    label: const Text('Message', style: TextStyle(fontWeight: FontWeight.w800)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.tierHighlight,
                      foregroundColor: AppTheme.textPrimary,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
                if (store.about != null) ...[
                  const SizedBox(height: 14),
                  Text(store.about!, style: const TextStyle(fontSize: 14, height: 1.5, color: Color(0xFF3C4043))),
                ],
                if (store.mainCategories.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final c in store.mainCategories)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F3F4),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(c, style: const TextStyle(fontSize: 12.5)),
                        ),
                    ],
                  ),
                ],
                if (facts.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  for (final (label, value) in facts) _FactRow(label: label, value: value),
                ],
                if (store.phone != null || store.contactName != null) ...[
                  const Divider(height: 28),
                  const Text('Contact', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  if (store.contactName != null) _FactRow(label: 'Name', value: store.contactName!),
                  if (store.phone != null)
                    _FactRow(
                      label: 'Phone',
                      value: store.phone!,
                      onTap: () {
                        Clipboard.setData(ClipboardData(text: store.phone!));
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(const SnackBar(content: Text('Phone number copied')));
                      },
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FactRow extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback? onTap;
  const _FactRow({required this.label, required this.value, this.onTap});

  @override
  Widget build(BuildContext context) {
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 150,
            child: Text(label, style: const TextStyle(fontSize: 13.5, color: Color(0xFF5F6368))),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 13.5,
                color: onTap != null ? AppTheme.secondaryGold : AppTheme.textPrimary,
                fontWeight: onTap != null ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ),
        ],
      ),
    );
    return onTap == null ? row : InkWell(onTap: onTap, child: row);
  }
}
