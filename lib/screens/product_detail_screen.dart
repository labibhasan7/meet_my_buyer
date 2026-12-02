import 'package:flutter/material.dart';
import 'package:meet_my_app_buyer/core/share_product.dart';
import 'package:meet_my_app_buyer/screens/chat_screen.dart';
import 'package:meet_my_app_buyer/models/chat.dart';
import 'package:meet_my_app_buyer/core/format.dart';
import 'package:meet_my_app_buyer/models/product.dart';
import 'package:meet_my_app_buyer/providers/auth_provider.dart';
import 'package:meet_my_app_buyer/providers/cart_provider.dart';
import 'package:meet_my_app_buyer/providers/wishlist_provider.dart';
import 'package:meet_my_app_buyer/screens/auth/login_screen.dart';
import 'package:meet_my_app_buyer/screens/cart.dart';
import 'package:meet_my_app_buyer/screens/checkout.dart';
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

  /// The loaded product (for Share).
  ProductDetail? _loaded;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<ProductDetail> _load() => _catalog.getProduct(widget.productId).then((p) {
        if (mounted) setState(() => _loaded = p);
        return p;
      });

  void _reload() => setState(() => _future = _load());

  void _share(BuildContext btnContext) {
    final p = _loaded?.summary ?? widget.preview;
    if (p == null) return;
    shareProduct(
      btnContext,
      productId: widget.productId,
      name: p.name,
      price: '${p.priceLabel} / ${shortUnit(p.unit)}',
      moq: formatQuantity(p.moq, p.unit),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: AppTheme.primaryGold,
        surfaceTintColor: AppTheme.primaryGold,
        centerTitle: true,
        automaticallyImplyLeading: false,
        leadingWidth: 64,
        leading: Center(
          child: _RoundButton(
            tooltip: 'Back',
            onTap: () => Navigator.of(context).maybePop(),
            child: const Icon(Icons.chevron_left, size: 24, color: AppTheme.textPrimary),
          ),
        ),
        title: const Text(
          'Product',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
        ),
        actions: [
          if (_loaded != null || widget.preview != null)
            Builder(
              builder: (btnContext) => Center(
                child: _RoundButton(
                  tooltip: 'Share',
                  onTap: () => _share(btnContext),
                  child: const Icon(Icons.share_outlined, size: 20, color: AppTheme.textPrimary),
                ),
              ),
            ),
          const SizedBox(width: 8),
          const Center(child: _RoundButton(tooltip: 'Cart', child: CartButton(color: AppTheme.textPrimary))),
          const SizedBox(width: 12),
        ],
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
  final _pageController = PageController();

  ProductDetail get product => widget.product;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  /// Why this product can't be ordered here, or null if it can.
  String? _blockedReason(BuildContext context) {
    final p = product.summary;
    if (!product.isActive) return 'This product is not available right now.';
    if (!p.canOrder) {
      return 'This product is not linked to a store and cannot be ordered.';
    }
    if (!product.canOrder) {
      return 'The seller has not set a price for this product yet.';
    }
    final userId = context.select<AuthProvider, String?>((a) => a.userId);
    if (userId != null && userId == p.sellerId) {
      return 'This is your own product.';
    }
    return null;
  }

  Future<void> _openOrderSheet() async {
    final choice = await showProductOrderSheet(context, product: product);
    if (choice == null || !mounted) return;
    if (choice.confirmOrder) {
      // Confirm Order / Buy Now: straight to checkout for just this product.
      final line = CartProvider.linesFor(
        product: product,
        lines: [for (final l in choice.lines) (variant: l.variant, quantity: l.quantity)],
      );
      if (line == null) return;
      final ok = await requireLogin(context, reason: 'Log in to place your order.');
      if (!ok || !mounted) return;
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => Checkout(buyNow: line)));
      return;
    }
    final cart = context.read<CartProvider>();
    for (final l in choice.lines) {
      cart.add(product: product, variant: l.variant, quantity: l.quantity);
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Added to cart'),
          action: SnackBarAction(
            label: 'View cart',
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CartScreen())),
          ),
        ),
      );
  }

  /// Opens the chat with the store, with this product attached.
  Future<void> _contactSeller() async {
    final p = product.summary;
    final sellerId = p.sellerId;
    if (sellerId == null) return;
    await openChatWithStore(
      context,
      sellerId: sellerId,
      about: ChatAttachment.product(ChatProductCard(
        id: p.id,
        name: p.name,
        imageUrl: p.imageUrl,
        currency: p.currency,
        priceMin: p.priceMin,
        priceMax: p.priceMax,
        moq: p.moq,
        unit: p.unit,
      )),
    );
  }

  Future<void> _openStore() async {
    final sellerId = product.summary.sellerId;
    if (sellerId == null) return;
    final ok = await requireLogin(
      context,
      reason: 'Log in to view this store.',
    );
    if (!ok || !mounted) return;
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => StoreScreen(sellerId: sellerId)));
  }

  @override
  Widget build(BuildContext context) {
    final p = product.summary;
    // Only the photos added in the product's Photos section (variation photos
    // are shown in the order sheet). Falls back if the product has none.
    final images = p.imageUrls.isNotEmpty ? p.imageUrls : product.allImages;
    final blocked = _blockedReason(context);
    final saved = context.select<WishlistProvider, bool>(
      (w) => w.contains(p.id),
    );

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              _ImageCarousel(
                controller: _pageController,
                images: images,
                index: _imageIndex,
                onChanged: (i) => setState(() => _imageIndex = i),
              ),
              const SizedBox(height: 16),
              if (p.category != null) ...[
                Text(
                  p.category!.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                    color: AppTheme.priceText,
                  ),
                ),
                const SizedBox(height: 4),
              ],
              Text(
                p.name,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  height: 1.25,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 14),
              _PriceTiers(product: product),
              const SizedBox(height: 10),
              _OrderInfoCard(product: product),
              if (product.description != null) ...[
                const SizedBox(height: 22),
                const _SectionTitle('Description'),
                const SizedBox(height: 10),
                _DescriptionView(text: product.description!),
              ],
              if (p.sellerId != null) ...[
                const SizedBox(height: 22),
                _StoreTile(seller: p.seller, onTap: _openStore),
              ],
            ],
          ),
        ),
        _BottomBar(
          saved: saved,
          blockedReason: blocked,
          onStore: p.sellerId == null ? null : _openStore,
          onContact: p.sellerId == null ? null : _contactSeller,
          onSave: () => context.read<WishlistProvider>().toggle(p),
          onAddToCart: _openOrderSheet,
          onBuyNow: _openOrderSheet,
        ),
      ],
    );
  }
}

// ── Pieces ───────────────────────────────────────────────────────────────────

/// Light grey round button used in the app bar.
class _RoundButton extends StatelessWidget {
  final Widget child;
  final String tooltip;
  final VoidCallback? onTap;
  const _RoundButton({required this.child, required this.tooltip, this.onTap});

  @override
  Widget build(BuildContext context) {
    final circle = Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: const BoxDecoration(color: AppTheme.softSurface, shape: BoxShape.circle),
      child: child,
    );
    if (onTap == null) return circle;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(customBorder: const CircleBorder(), onTap: onTap, child: circle),
      ),
    );
  }
}

class _ImageCarousel extends StatelessWidget {
  final PageController controller;
  final List<String> images;
  final int index;
  final ValueChanged<int> onChanged;

  const _ImageCarousel({required this.controller, required this.images, required this.index, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(color: AppTheme.softSurface, borderRadius: BorderRadius.circular(18)),
      clipBehavior: Clip.antiAlias,
      child: AspectRatio(
        aspectRatio: 1.1,
        child: Stack(
          alignment: Alignment.bottomCenter,
          children: [
            Positioned.fill(
              child: images.isEmpty
                  ? const NetworkImageBox(url: null)
                  : PageView.builder(
                      controller: controller,
                      itemCount: images.length,
                      onPageChanged: onChanged,
                      itemBuilder: (_, i) => NetworkImageBox(url: images[i]),
                    ),
            ),
            if (images.length > 1)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < images.length; i++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.symmetric(horizontal: 2.5),
                        width: i == index ? 16 : 5,
                        height: 5,
                        decoration: BoxDecoration(
                          color: i == index ? AppTheme.tierHighlight : const Color(0xFFC9C4BA),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(text, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: AppTheme.textPrimary));
  }
}

/// One card per price tier: price over its quantity range on brand yellow,
/// all cards alike. Products without tiers show their price range in one card.
class _PriceTiers extends StatelessWidget {
  final ProductDetail product;
  const _PriceTiers({required this.product});

  @override
  Widget build(BuildContext context) {
    final p = product.summary;
    final cards = <(String, String)>[];
    if (p.priceTiers.isNotEmpty) {
      for (var i = 0; i < p.priceTiers.length; i++) {
        cards.add((formatMoney(p.currency, p.priceTiers[i].price), tierRangeLabel(p.priceTiers, i, p.unit)));
      }
    } else {
      cards.add((p.priceLabel, 'per ${shortUnit(p.unit)}'));
    }

    Widget card(int i) {
      // Every tier looks the same: a brand-yellow card with dark text.
      return Container(
        padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
        decoration: BoxDecoration(
          color: AppTheme.brand,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(color: AppTheme.brand.withValues(alpha: 0.35), blurRadius: 10, offset: const Offset(0, 3)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                cards[i].$1,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              cards[i].$2,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Color(0xFF3D3420)),
            ),
          ],
        ),
      );
    }

    // Up to three cards share the width; more scroll sideways.
    if (cards.length <= 3) {
      return Row(
        children: [
          for (var i = 0; i < cards.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(child: card(i)),
          ],
          // A single card shouldn't stretch across the whole page.
          if (cards.length == 1) const Spacer(flex: 1),
        ],
      );
    }
    return SizedBox(
      height: 84,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: cards.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) => SizedBox(width: 124, child: card(i)),
      ),
    );
  }
}

/// Sample price (when offered) and minimum order, in one grey card.
class _OrderInfoCard extends StatelessWidget {
  final ProductDetail product;
  const _OrderInfoCard({required this.product});

  @override
  Widget build(BuildContext context) {
    final p = product.summary;
    final rows = <(String, String)>[
      if (product.sampleAvailable)
        ('Sample price', product.samplePrice != null ? formatMoney(p.currency, product.samplePrice!) : 'Ask the seller'),
      ('Minimum order', formatQuantity(p.moq, p.unit)),
    ];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(color: AppTheme.softSurface, borderRadius: BorderRadius.circular(14)),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: AppTheme.hairline),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 13),
              child: Row(
                children: [
                  Expanded(
                    child: Text(rows[i].$1, style: const TextStyle(fontSize: 13.5, color: Color(0xFF55514A))),
                  ),
                  Text(
                    rows[i].$2,
                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _KeyValueRows extends StatelessWidget {
  final List<(String, String)> rows;
  const _KeyValueRows(this.rows);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final (label, value) in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 110,
                  child: Text(label, style: const TextStyle(fontSize: 13.5, color: Color(0xFF6B665E))),
                ),
                Expanded(
                  child: Text(value, style: const TextStyle(fontSize: 13.5, color: AppTheme.textPrimary)),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// A description written as "Key: value" lines shows as a table; any other
/// text shows as a paragraph.
class _DescriptionView extends StatelessWidget {
  final String text;
  const _DescriptionView({required this.text});

  @override
  Widget build(BuildContext context) {
    final lines = text.split(RegExp(r'\r?\n')).map((l) => l.trim()).where((l) => l.isNotEmpty).toList();
    final pairs = <(String, String)>[];
    for (final line in lines) {
      final i = line.indexOf(':');
      if (i <= 0 || i > 30 || i == line.length - 1) {
        pairs.clear();
        break;
      }
      pairs.add((line.substring(0, i).trim(), line.substring(i + 1).trim()));
    }
    if (pairs.isNotEmpty && pairs.length == lines.length) return _KeyValueRows(pairs);
    return Text(text, style: const TextStyle(fontSize: 14, height: 1.55, color: Color(0xFF3C3A36)));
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
      color: AppTheme.softSurface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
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
                      seller?.isVerified == true ? 'Verified seller' : 'View store',
                      style: const TextStyle(fontSize: 12.5, color: Color(0xFF6B665E)),
                    ),
                  ],
                ),
              ),
              const Text('Visit store', style: TextStyle(fontWeight: FontWeight.w700, color: AppTheme.priceText)),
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
  final VoidCallback? onStore;
  final VoidCallback? onContact;
  final VoidCallback onSave;
  final VoidCallback onAddToCart;
  final VoidCallback onBuyNow;

  const _BottomBar({
    required this.saved,
    required this.blockedReason,
    required this.onStore,
    required this.onContact,
    required this.onSave,
    required this.onAddToCart,
    required this.onBuyNow,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = blockedReason == null;
    // On narrow screens the store and chat icons give way to the buttons.
    final isNarrow = MediaQuery.of(context).size.width < 360;

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Colors.grey.shade200)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 8,
              offset: const Offset(0, -2),
            ),
          ],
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
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: Color(0xFF5F6368),
                  ),
                ),
              ),
            Row(
              children: [
                if (!isNarrow) ...[
                  if (onStore != null)
                    _CompactIconButton(
                      icon: Icons.store_outlined,
                      tooltip: 'Visit store',
                      onTap: onStore!,
                    ),
                  if (onContact != null)
                    _CompactIconButton(
                      icon: Icons.chat_bubble_outline_rounded,
                      tooltip: 'Message seller',
                      onTap: onContact!,
                    ),
                ],
                _CompactIconButton(
                  icon: saved
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  iconColor: saved ? const Color(0xFFD32F2F) : null,
                  tooltip: saved ? 'Remove from wishlist' : 'Save to wishlist',
                  onTap: onSave,
                ),
                const SizedBox(width: 6),
                Expanded(
                  flex: 2,
                  child: OutlinedButton(
                    onPressed: enabled ? onAddToCart : null,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.priceText,
                      side: BorderSide(
                        color: enabled
                            ? AppTheme.priceText
                            : Colors.grey.shade300,
                        width: 1.5,
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      minimumSize: const Size(0, 44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'Add to Cart',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 3,
                  child: ElevatedButton(
                    onPressed: enabled ? onBuyNow : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryGold,
                      foregroundColor: Colors.black,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      minimumSize: const Size(0, 44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'Buy Now',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    ),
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

/// A compact icon button (no 48x48 minimum) so the bar fits on phones.
class _CompactIconButton extends StatelessWidget {
  final IconData icon;
  final Color? iconColor;
  final String tooltip;
  final VoidCallback onTap;

  const _CompactIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(icon, color: iconColor ?? const Color(0xFF4F4632), size: 22),
      tooltip: tooltip,
      onPressed: onTap,
      padding: const EdgeInsets.all(6),
      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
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
        AspectRatio(
          aspectRatio: 1.1,
          child: NetworkImageBox(url: p.imageUrl, fit: BoxFit.contain),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                p.name,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                p.priceLabel,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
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
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFF5F6368)),
            ),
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

  const StoreAvatar({
    super.key,
    required this.name,
    this.logoUrl,
    this.size = 40,
  });

  String get _initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final fallback = Center(
      child: Text(
        _initials,
        style: TextStyle(
          fontSize: size * 0.36,
          fontWeight: FontWeight.w700,
          color: const Color(0xFF6D5100),
        ),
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
          : Image.network(
              logoUrl!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => fallback,
            ),
    );
  }
}
