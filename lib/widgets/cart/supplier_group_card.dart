import 'package:flutter/material.dart';
import 'package:meet_my_app_buyer/models/cart_supplier_model.dart';
import 'package:meet_my_app_buyer/providers/auth_provider.dart';
import 'package:meet_my_app_buyer/providers/cart_provider.dart';
import 'package:meet_my_app_buyer/screens/auth/login_screen.dart';
import 'package:meet_my_app_buyer/screens/product_detail_screen.dart' show StoreAvatar;
import 'package:meet_my_app_buyer/screens/store_screen.dart';
import 'package:meet_my_app_buyer/widgets/cart/cart_item_card.dart';
import 'package:provider/provider.dart';

/// One seller's items in the cart. Each seller gets a separate order.
class SupplierGroupCard extends StatelessWidget {
  final CartSupplier supplier;

  const SupplierGroupCard({super.key, required this.supplier});

  Future<void> _openStore(BuildContext context) async {
    if (!context.read<AuthProvider>().isSignedIn) {
      final ok = await requireLogin(context, reason: 'Log in to view this store.');
      if (!ok || !context.mounted) return;
    }
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => StoreScreen(sellerId: supplier.id)));
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      color: Colors.white,
      child: Column(
        children: [
          InkWell(
            onTap: () => _openStore(context),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 14, 8),
              child: Row(
                children: [
                  Checkbox(
                    value: supplier.isSelected,
                    onChanged: (v) => context.read<CartProvider>().setSupplierSelected(supplier, v ?? false),
                  ),
                  StoreAvatar(name: supplier.name, logoUrl: supplier.logoUrl, size: 30),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      supplier.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                  ),
                  if (supplier.isVerified)
                    const Text('Verified', style: TextStyle(fontSize: 12, color: Color(0xFF137333))),
                  const SizedBox(width: 4),
                  const Icon(Icons.chevron_right, color: Color(0xFF80868B)),
                ],
              ),
            ),
          ),
          const Divider(height: 1),
          for (final item in supplier.items) CartItemCard(supplierId: supplier.id, item: item),
        ],
      ),
    );
  }
}
