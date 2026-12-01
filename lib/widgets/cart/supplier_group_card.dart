import 'package:flutter/material.dart';
import 'package:meet_my_app_buyer/models/cart_supplier_model.dart';
import 'package:meet_my_app_buyer/providers/cart_provider.dart';
import 'package:meet_my_app_buyer/screens/auth/login_screen.dart';
import 'package:meet_my_app_buyer/screens/product_detail_screen.dart' show StoreAvatar;
import 'package:meet_my_app_buyer/screens/store_screen.dart';
import 'package:meet_my_app_buyer/theme/app_theme.dart';
import 'package:meet_my_app_buyer/widgets/cart/cart_check.dart';
import 'package:meet_my_app_buyer/widgets/cart/cart_item_card.dart';
import 'package:provider/provider.dart';

/// One seller's items in the cart, as a white card. Each seller gets a
/// separate order.
class SupplierGroupCard extends StatelessWidget {
  final CartSupplier supplier;

  const SupplierGroupCard({super.key, required this.supplier});

  Future<void> _openStore(BuildContext context) async {
    final ok = await requireLogin(context, reason: 'Log in to view this store.');
    if (!ok || !context.mounted) return;
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => StoreScreen(sellerId: supplier.id)));
  }

  @override
  Widget build(BuildContext context) {
    final pricing = supplier.pricing;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          InkWell(
            onTap: () => _openStore(context),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 12, 12, 12),
              child: Row(
                children: [
                  CartCheck(
                    value: supplier.isSelected,
                    label: 'Select all from ${supplier.name}',
                    onChanged: (v) => context.read<CartProvider>().setSupplierSelected(supplier, v),
                  ),
                  const SizedBox(width: 8),
                  StoreAvatar(name: supplier.name, logoUrl: supplier.logoUrl, size: 36),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      supplier.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                    ),
                  ),
                  if (supplier.isVerified)
                    const Padding(
                      padding: EdgeInsets.only(right: 4),
                      child: Text('Verified',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF2E7D32))),
                    ),
                  const Icon(Icons.chevron_right, color: Color(0xFF8A847A)),
                ],
              ),
            ),
          ),
          const Divider(height: 1, color: AppTheme.hairline),
          for (var i = 0; i < supplier.items.length; i++) ...[
            if (i > 0) const Divider(height: 1, indent: 52, color: AppTheme.hairline),
            CartItemCard(supplierId: supplier.id, item: supplier.items[i], pricing: pricing),
          ],
        ],
      ),
    );
  }
}
