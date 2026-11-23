import 'package:flutter/material.dart';
import 'package:meet_my_app_buyer/core/format.dart';
import 'package:meet_my_app_buyer/models/product.dart';
import 'package:meet_my_app_buyer/providers/auth_provider.dart';
import 'package:meet_my_app_buyer/providers/cart_provider.dart';
import 'package:meet_my_app_buyer/providers/wishlist_provider.dart';
import 'package:meet_my_app_buyer/screens/auth/login_screen.dart';
import 'package:meet_my_app_buyer/screens/cart.dart';
import 'package:meet_my_app_buyer/screens/product_botton_sheet.dart';
import 'package:meet_my_app_buyer/screens/store_screen.dart';
import 'package:meet_my_app_buyer/services/catalog_service.dart';
import 'package:meet_my_app_buyer/theme/app_theme.dart';
import 'package:meet_my_app_buyer/widgets/catalog/cart_button.dart';
import 'package:meet_my_app_buyer/widgets/catalog/network_image_box.dart';
import 'package:provider/provider.dart';

class ProductDetailScreen extends StatefulWidget {
  final String productId;

  /// List data shown while the full product loads.
  final Product? preview;

  const ProductDetailScreen({super.key, required this.productId, this.preview});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  final _catalog = CatalogService();
  late Future<ProductDetail> _future;

  @override
  void initState() {
    super.initState();
    _future = _catalog.getProduct(widget.productId);
  }

  void _reload() => setState(() => _future = _catalog.getProduct(widget.productId));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: const Text('Product', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        actions: const [CartButton(), SizedBox(width: 4)],
      ),
      body: FutureBuilder<ProductDetail>(
        future: _future,
        builder: (context, snap) {
          if (snap.hasError) {
            return _ErrorView(message: snap.error.toString(), onRetry: _reload);
          }
          if (!snap.hasData) {
            return _LoadingView(preview: widget.preview);
          }
          return _ProductView(product: snap.data!);
        },
      ),
    );
  }
}

class _ProductView extends StatefulWidget {
  final ProductDetail product;
  const _ProductView({required this.product});

  @override
  State<_ProductView> createState() => _ProductViewState();
}

class _ProductViewState extends State<_ProductView> {
  int _imageIndex = 0;

  ProductDetail get product => widget.product;

  /// Why this product can't be ordered here, or null if it can.
  String? _blockedReason(BuildContext context) {
    final p = product.summary;
    if (!product.isActive) return 'This product is not available right now.';
    if (!p.canOrder) return 'This product is not linked to a store and cannot be ordered.';
    if (!product.canOrder) return 'The seller has not set a price for this product yet.';
    final userId = context.select<AuthProvider, String?>((a) => a.userId);
    if (userId != null && userId == p.sellerId) return 'This is your own product.';
    return null;
  }

  Future<void> _openOrderSheet({required bool goToCart}) async {
    final choice = await showProductOrderSheet(
      context,
      product: product,
      confirmLabel: goToCart ? 'Buy now' : 'Add to cart',
    );
    if (choice == null || !mounted) return;
    context.read<CartProvider>().add(product: product, variant: choice.variant, quantity: choice.quantity);
    if (goToCart) {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CartScreen()));
    } else {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: const Text('Added to cart'),
          action: SnackBarAction(
            label: 'View cart',
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CartScreen())),
          ),
        ));
    }
  }

  Future<void> _openStore() async {
    final sellerId = product.summary.sellerId;
    if (sellerId == null) return;
    final ok = await requireLogin(context, reason: 'Log in to view this store.');
    if (!ok || !mounted) return;
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => StoreScreen(sellerId: sellerId)));
  }

  @override
  Widget build(BuildContext context) {
    final p = product.summary;
    final images = product.allImages;
    final blocked = _blockedReason(context);
    final saved = context.select<WishlistProvider, bool>((w) => w.contains(p.id));

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              _ImageCarousel(
                images: images,
                index: _imageIndex,
                onChanged: (i) => setState(() => _imageIndex = i),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (p.category != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          p.category!,
                          style: const TextStyle(fontSize: 12.5, color: Color(0xFF5F6368)),
                        ),
                      ),
                    Text(
                      p.name,
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        height: 1.3,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      p.priceLabel,
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                    ),
                    Text(
                      'per ${shortUnit(p.unit)}  ·  Minimum order ${formatQuantity(p.moq, p.unit)}',
                      style: const TextStyle(fontSize: 13, color: Color(0xFF5F6368)),
                    ),
                    const SizedBox(height: 20),
                    if (!product.hasVariants && p.priceTiers.isNotEmpty) ...[
                      _PriceTierTable(tiers: p.priceTiers, currency: p.currency, unit: p.unit),
                      const SizedBox(height: 20),
                    ],
                    if (product.hasVariants) ...[
                      _VariationsSummary(product: product),
                      const SizedBox(height: 20),
                    ],
                    _DetailsTable(product: product),
                    if (product.description != null) ...[
                      const SizedBox(height: 20),
                      const _SectionTitle('Description'),
                      const SizedBox(height: 8),
                      Text(
                        product.description!,
                        style: const TextStyle(fontSize: 14, height: 1.55, color: Color(0xFF3C4043)),
                      ),
                    ],
                    if (p.sellerId != null) ...[
                      const SizedBox(height: 20),
                      _StoreTile(seller: p.seller, onTap: _openStore),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        _BottomBar(
          saved: saved,
          blockedReason: blocked,
          onSave: () => context.read<WishlistProvider>().toggle(p),
          onAddToCart: () => _openOrderSheet(goToCart: false),
          onBuyNow: () => _openOrderSheet(goToCart: true),
        ),
      ],
    );
  }
}

// ── Pieces ───────────────────────────────────────────────────────────────────

class _ImageCarousel extends StatelessWidget {
  final List<String> images;
  final int index;
  final ValueChanged<int> onChanged;

  const _ImageCarousel({required this.images, required this.index, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1.1,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          images.isEmpty
              ? const NetworkImageBox(url: null)
              : PageView.builder(
                  itemCount: images.length,
                  onPageChanged: onChanged,
                  itemBuilder: (_, i) => NetworkImageBox(url: images[i], fit: BoxFit.contain),
                ),
          if (images.length > 1)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < images.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: i == index ? 16 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: i == index ? AppTheme.secondaryGold : const Color(0xFFDADCE0),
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

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(text, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.textPrimary));
  }
}

class _PriceTierTable extends StatelessWidget {
  final List<PriceTier> tiers;
  final String currency;
  final String? unit;

  const _PriceTierTable({required this.tiers, required this.currency, required this.unit});

  String _range(PriceTier t, PriceTier? next) {
    final u = shortUnit(unit);
    final max = t.maxQty ?? (next != null ? next.minQty - 1 : null);
    if (max == null || max < t.minQty) return '${t.minQty}+ $u';
    if (max == t.minQty) return '${t.minQty} $u';
    return '${t.minQty} - $max $u';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle('Wholesale pricing'),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFFE8EAED)),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            children: [
              for (var i = 0; i < tiers.length; i++)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  decoration: BoxDecoration(
                    border: i == 0 ? null : const Border(top: BorderSide(color: Color(0xFFE8EAED))),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _range(tiers[i], i + 1 < tiers.length ? tiers[i + 1] : null),
                          style: const TextStyle(fontSize: 13.5, color: Color(0xFF3C4043)),
                        ),
                      ),
                      Text(
                        formatMoney(currency, tiers[i].price),
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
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

class _VariationsSummary extends StatelessWidget {
  final ProductDetail product;
  const _VariationsSummary({required this.product});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final type in product.variationTypes) ...[
          _SectionTitle(type),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final value in product.optionsFor(type))
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    border: Border.all(color: const Color(0xFFDADCE0)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(value, style: const TextStyle(fontSize: 13)),
                ),
            ],
          ),
          const SizedBox(height: 14),
        ],
        const Text(
          'Each variation has its own price. Choose one when adding to cart.',
          style: TextStyle(fontSize: 12.5, color: Color(0xFF5F6368)),
        ),
      ],
    );
  }
}

class _DetailsTable extends StatelessWidget {
  final ProductDetail product;
  const _DetailsTable({required this.product});

  @override
  Widget build(BuildContext context) {
    final p = product.summary;
    final rows = <(String, String)>[
      ('Minimum order', formatQuantity(p.moq, p.unit)),
      if (p.unit != null) ('Unit', p.unit!),
      if (!product.hasVariants && product.stock != null) ('In stock', formatQuantity(product.stock!, p.unit)),
      if (product.sampleAvailable)
        ('Samples', product.samplePrice != null ? '${formatMoney(p.currency, product.samplePrice!)} (ask the seller)' : 'Available (ask the seller)'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle('Details'),
        const SizedBox(height: 4),
        for (final (label, value) in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 120,
                  child: Text(label, style: const TextStyle(fontSize: 13.5, color: Color(0xFF5F6368))),
                ),
                Expanded(child: Text(value, style: const TextStyle(fontSize: 13.5, color: AppTheme.textPrimary))),
              ],
            ),
          ),
      ],
    );
  }
}

class _StoreTile extends StatelessWidget {
  final SellerSummary? seller;
  final VoidCallback onTap;
  const _StoreTile({required this.seller, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final name = seller?.displayName ?? 'Seller';
    return Material(
      color: const Color(0xFFF8F9FA),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              StoreAvatar(name: name, logoUrl: seller?.logoUrl, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(
                      seller?.isVerified == true ? 'Verified seller' : 'Seller',
                      style: const TextStyle(fontSize: 12.5, color: Color(0xFF5F6368)),
                    ),
                  ],
                ),
              ),
              const Text('Visit store', style: TextStyle(fontWeight: FontWeight.w600, color: AppTheme.secondaryGold)),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  final bool saved;
  final String? blockedReason;
  final VoidCallback onSave;
  final VoidCallback onAddToCart;
  final VoidCallback onBuyNow;

  const _BottomBar({
    required this.saved,
    required this.blockedReason,
    required this.onSave,
    required this.onAddToCart,
    required this.onBuyNow,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = blockedReason == null;
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Color(0xFFE8EAED))),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!enabled)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  blockedReason!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12.5, color: Color(0xFF5F6368)),
                ),
              ),
            Row(
              children: [
                IconButton(
                  onPressed: onSave,
                  tooltip: saved ? 'Remove from wishlist' : 'Save to wishlist',
                  icon: Icon(
                    saved ? Icons.favorite : Icons.favorite_border,
                    color: saved ? const Color(0xFFD93025) : const Color(0xFF5F6368),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: OutlinedButton(
                    onPressed: enabled ? onAddToCart : null,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.textPrimary,
                      minimumSize: const Size(0, 46),
                      side: const BorderSide(color: Color(0xFFDADCE0)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text('Add to cart', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: enabled ? onBuyNow : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryGold,
                      foregroundColor: AppTheme.textPrimary,
                      elevation: 0,
                      minimumSize: const Size(0, 46),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text('Buy now', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadingView extends StatelessWidget {
  final Product? preview;
  const _LoadingView({this.preview});

  @override
  Widget build(BuildContext context) {
    final p = preview;
    if (p == null) return const Center(child: CircularProgressIndicator());
    return ListView(
      children: [
        AspectRatio(aspectRatio: 1.1, child: NetworkImageBox(url: p.imageUrl, fit: BoxFit.contain)),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(p.name, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              Text(p.priceLabel, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              const SizedBox(height: 24),
              const Center(child: CircularProgressIndicator()),
            ],
          ),
        ),
      ],
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF5F6368))),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}

/// Store logo, or the store's initials when there is no logo.
class StoreAvatar extends StatelessWidget {
  final String name;
  final String? logoUrl;
  final double size;

  const StoreAvatar({super.key, required this.name, this.logoUrl, this.size = 40});

  String get _initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final fallback = Center(
      child: Text(
        _initials,
        style: TextStyle(fontSize: size * 0.36, fontWeight: FontWeight.w700, color: const Color(0xFF6D5100)),
      ),
    );
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4C2),
        borderRadius: BorderRadius.circular(size * 0.22),
        border: Border.all(color: const Color(0xFFE8EAED)),
      ),
      clipBehavior: Clip.antiAlias,
      child: logoUrl == null
          ? fallback
          : Image.network(logoUrl!, fit: BoxFit.cover, errorBuilder: (_, _, _) => fallback),
    );
  }
}
