import 'package:flutter/material.dart';
import 'package:meet_my_app_buyer/core/format.dart';
import 'package:meet_my_app_buyer/providers/cart_provider.dart';
import 'package:meet_my_app_buyer/screens/auth/login_screen.dart';
import 'package:meet_my_app_buyer/screens/checkout.dart';
import 'package:meet_my_app_buyer/theme/app_theme.dart';
import 'package:meet_my_app_buyer/widgets/cart/supplier_group_card.dart';
import 'package:provider/provider.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final suppliers = cart.suppliers;

    final selected = [for (final s in suppliers) ...s.selectedItems];
    final belowMoq = selected.where((i) => !i.meetsMoq).length;
    final sellerCount = suppliers.where((s) => s.selectedItems.isNotEmpty).length;
    // Carts can mix currencies only in theory; show the first one.
    final currency = selected.isEmpty ? 'BDT' : selected.first.currency;
    final total = selected.fold<double>(0, (sum, i) => sum + i.subtotal);

    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: const Text('Cart', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
      ),
      body: suppliers.isEmpty
          ? const Center(
              child: Text('Your cart is empty.', style: TextStyle(fontSize: 15, color: Color(0xFF5F6368))),
            )
          : ListView(
              padding: const EdgeInsets.only(top: 10, bottom: 16),
              children: [
                for (final s in suppliers) SupplierGroupCard(key: ValueKey(s.id), supplier: s),
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 4, 16, 0),
                  child: Text(
                    'Each seller receives a separate order. Prices shown are estimates; '
                    'the seller confirms the final price and sets the delivery charge.',
                    style: TextStyle(fontSize: 12.5, height: 1.45, color: Color(0xFF5F6368)),
                  ),
                ),
              ],
            ),
      bottomNavigationBar: suppliers.isEmpty
          ? null
          : SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: Color(0xFFE8EAED))),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            formatMoney(currency, total),
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                          ),
                          Text(
                            belowMoq > 0
                                ? '$belowMoq item${belowMoq == 1 ? '' : 's'} below minimum order'
                                : '${selected.length} item${selected.length == 1 ? '' : 's'}'
                                    '${sellerCount > 1 ? ' from $sellerCount sellers' : ''}',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: belowMoq > 0 ? const Color(0xFFB3261E) : const Color(0xFF5F6368),
                            ),
                          ),
                        ],
                      ),
                    ),
                    ElevatedButton(
                      onPressed: selected.isEmpty || belowMoq > 0
                          ? null
                          : () async {
                              final ok = await requireLogin(context, reason: 'Log in to place your order.');
                              if (!ok || !context.mounted) return;
                              Navigator.of(context).push(MaterialPageRoute(builder: (_) => const Checkout()));
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryGold,
                        foregroundColor: AppTheme.textPrimary,
                        elevation: 0,
                        minimumSize: const Size(140, 46),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      child: const Text('Checkout', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
