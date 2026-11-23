import 'package:flutter/material.dart';
import 'package:meet_my_app_buyer/models/product.dart';
import 'package:meet_my_app_buyer/providers/wishlist_provider.dart';
import 'package:meet_my_app_buyer/screens/product_detail_screen.dart';
import 'package:meet_my_app_buyer/theme/app_theme.dart';
import 'package:meet_my_app_buyer/widgets/catalog/network_image_box.dart';
import 'package:provider/provider.dart';

/// Grid card for a marketplace product.
class ProductCard extends StatelessWidget {
  final Product product;

  /// Hide the store name (e.g. on that store's own page).
  final bool showSeller;

  const ProductCard({super.key, required this.product, this.showSeller = true});

  @override
  Widget build(BuildContext context) {
    final saved = context.select<WishlistProvider, bool>((w) => w.contains(product.id));
    final seller = product.seller;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => ProductDetailScreen(productId: product.id, preview: product)),
        ),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE8EAED)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 1,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    NetworkImageBox(url: product.imageUrl),
                    Positioned(
                      top: 6,
                      right: 6,
                      child: _SaveButton(
                        saved: saved,
                        onTap: () => context.read<WishlistProvider>().toggle(product),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          height: 1.3,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        product.priceLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        product.moqLabel,
                        style: const TextStyle(fontSize: 11.5, color: Color(0xFF5F6368)),
                      ),
                      if (showSeller && seller != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          seller.isVerified ? '${seller.displayName}  ·  Verified' : seller.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11.5, color: Color(0xFF80868B)),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SaveButton extends StatelessWidget {
  final bool saved;
  final VoidCallback onTap;
  const _SaveButton({required this.saved, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.92),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(
            saved ? Icons.favorite : Icons.favorite_border,
            size: 18,
            color: saved ? const Color(0xFFD93025) : const Color(0xFF5F6368),
            semanticLabel: saved ? 'Remove from wishlist' : 'Save to wishlist',
          ),
        ),
      ),
    );
  }
}
