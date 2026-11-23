import 'package:flutter/material.dart';
import 'package:meet_my_app_buyer/providers/wishlist_provider.dart';
import 'package:meet_my_app_buyer/widgets/catalog/product_card.dart';
import 'package:provider/provider.dart';

/// Products saved with the heart button (kept on this device only).
class WishlistTab extends StatelessWidget {
  const WishlistTab({super.key});

  @override
  Widget build(BuildContext context) {
    final items = context.watch<WishlistProvider>().items;

    if (items.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 60),
        child: Center(
          child: Text(
            'Your wishlist is empty.\nTap the heart on a product to save it here.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, height: 1.5, color: Color(0xFF5F6368)),
          ),
        ),
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 220,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.58,
      ),
      itemBuilder: (context, i) => ProductCard(product: items[i]),
    );
  }
}
