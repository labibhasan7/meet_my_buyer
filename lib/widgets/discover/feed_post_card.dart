import 'package:flutter/material.dart';
import 'package:meet_my_app_buyer/core/format.dart';
import 'package:meet_my_app_buyer/models/post.dart';
import 'package:meet_my_app_buyer/models/product.dart';
import 'package:meet_my_app_buyer/screens/post_comments_screen.dart';
import 'package:meet_my_app_buyer/screens/product_detail_screen.dart';
import 'package:meet_my_app_buyer/screens/store_screen.dart';
import 'package:meet_my_app_buyer/services/post_service.dart';
import 'package:meet_my_app_buyer/theme/app_theme.dart';
import 'package:meet_my_app_buyer/widgets/catalog/network_image_box.dart';

/// A seller's post: header, text, photos, tagged products, Interested and comments.
class FeedPostCard extends StatefulWidget {
  final Post post;

  /// Hide the seller header link (e.g. on that seller's own store page).
  final bool linkToStore;

  const FeedPostCard({super.key, required this.post, this.linkToStore = true});

  @override
  State<FeedPostCard> createState() => _FeedPostCardState();
}

class _FeedPostCardState extends State<FeedPostCard> {
  final _service = PostService();
  late Post _post;
  bool _busy = false;
  int _imageIndex = 0;

  @override
  void initState() {
    super.initState();
    _post = widget.post;
  }

  @override
  void didUpdateWidget(covariant FeedPostCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.post != widget.post) _post = widget.post;
  }

  Future<void> _toggleInterested() async {
    if (_busy) return;
    final before = _post;
    final want = !before.isInterested;
    // Optimistic; the server's counts replace it.
    setState(() {
      _busy = true;
      _post = before.copyWith(
        isInterested: want,
        interestedCount: (before.interestedCount + (want ? 1 : -1)).clamp(0, 1 << 30),
      );
    });
    try {
      final (count, interested) = await _service.setInterested(before.id, want);
      if (mounted) setState(() => _post = _post.copyWith(interestedCount: count, isInterested: interested));
    } catch (e) {
      if (!mounted) return;
      setState(() => _post = before);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openComments() async {
    final count = await Navigator.of(context).push<int>(
      MaterialPageRoute(builder: (_) => PostCommentsScreen(post: _post)),
    );
    if (count != null && mounted) setState(() => _post = _post.copyWith(commentCount: count));
  }

  void _openStore() => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => StoreScreen(sellerId: _post.sellerId)),
      );

  @override
  Widget build(BuildContext context) {
    final p = _post;
    final header = Row(
      children: [
        StoreAvatar(name: p.sellerName, logoUrl: p.seller?.logoUrl, size: 40),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(p.sellerName, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
              Text(
                [
                  if (p.seller?.isVerified == true) 'Verified',
                  if (p.sellerBusinessType != null) p.sellerBusinessType!,
                  timeAgo(p.createdAt),
                ].where((s) => s.isNotEmpty).join('  ·  '),
                style: const TextStyle(fontSize: 12, color: Color(0xFF5F6368)),
              ),
            ],
          ),
        ),
      ],
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: widget.linkToStore ? InkWell(onTap: _openStore, child: header) : header,
          ),
          if (p.body != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Text(p.body!, style: const TextStyle(fontSize: 14, height: 1.5, color: Color(0xFF202124))),
            ),
          if (p.imageUrls.isNotEmpty) _gallery(p.imageUrls),
          if (p.products.isNotEmpty)
            SizedBox(
              height: 76,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                itemCount: p.products.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) => _TaggedProduct(product: p.products[i]),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
            child: Row(
              children: [
                if (!p.isMine)
                  TextButton.icon(
                    onPressed: _busy ? null : _toggleInterested,
                    icon: Icon(p.isInterested ? Icons.check_circle : Icons.add_circle_outline, size: 18),
                    label: Text(p.isInterested ? 'Interested' : 'Mark interested'),
                    style: TextButton.styleFrom(
                      foregroundColor: p.isInterested ? AppTheme.secondaryGold : const Color(0xFF3C4043),
                    ),
                  ),
                if (p.interestedCount > 0)
                  Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: Text('${p.interestedCount} interested',
                        style: const TextStyle(fontSize: 12.5, color: Color(0xFF5F6368))),
                  ),
                const Spacer(),
                TextButton(
                  onPressed: _openComments,
                  style: TextButton.styleFrom(foregroundColor: const Color(0xFF3C4043)),
                  child: Text(p.commentCount == 0
                      ? 'Comment'
                      : '${p.commentCount} comment${p.commentCount == 1 ? '' : 's'}'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _gallery(List<String> urls) {
    return AspectRatio(
      aspectRatio: 1.25,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          PageView.builder(
            itemCount: urls.length,
            onPageChanged: (i) => setState(() => _imageIndex = i),
            itemBuilder: (_, i) => NetworkImageBox(url: urls[i]),
          ),
          if (urls.length > 1)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < urls.length; i++)
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: i == _imageIndex ? 14 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: i == _imageIndex ? Colors.white : Colors.white.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(3),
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

class _TaggedProduct extends StatelessWidget {
  final Product product;
  const _TaggedProduct({required this.product});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF8F9FA),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => ProductDetailScreen(productId: product.id, preview: product)),
        ),
        child: Container(
          width: 220,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFE8EAED)),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: SizedBox(width: 52, height: 52, child: NetworkImageBox(url: product.imageUrl)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(product.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    Text(product.priceLabel, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                    Text(product.moqLabel, style: const TextStyle(fontSize: 11.5, color: Color(0xFF5F6368))),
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
