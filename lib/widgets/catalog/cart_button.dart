import 'package:flutter/material.dart';
import 'package:meet_my_app_buyer/providers/cart_provider.dart';
import 'package:meet_my_app_buyer/screens/cart.dart';
import 'package:provider/provider.dart';

/// App bar button that opens the cart, with the number of cart lines.
class CartButton extends StatelessWidget {
  final Color? color;
  const CartButton({super.key, this.color});

  @override
  Widget build(BuildContext context) {
    final count = context.select<CartProvider, int>((c) => c.lineCount);
    return IconButton(
      tooltip: 'Cart',
      onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CartScreen())),
      icon: Badge(
        isLabelVisible: count > 0,
        label: Text('$count'),
        child: Icon(Icons.shopping_cart_outlined, color: color),
      ),
    );
  }
}
