import 'package:flutter/material.dart';
import 'package:meet_my_app_buyer/core/format.dart';
import 'package:meet_my_app_buyer/models/cart_item_model.dart';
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
    // A product's variations count together towards its minimum order.
    final pricing = CartPricing(selected);
    final belowMoq = pricing.productsBelowMoq(selected);
    final sellerCount = suppliers.where((s) => s.selectedItems.isNotEmpty).length;
    final currency = selected.isEmpty ? 'BDT' : selected.first.currency;
    final total = pricing.total(selected);
    // Back button only when opened from another screen, not on the Cart tab.
    final canPop = Navigator.of(context).canPop();

    return Scaffold(
      backgroundColor: AppTheme.softSurface,
      appBar: AppBar(
        backgroundColor: AppTheme.primaryGold,
        surfaceTintColor: AppTheme.primaryGold,
        centerTitle: true,
        automaticallyImplyLeading: false,
        leadingWidth: 64,
        leading: canPop
            ? Center(
                child: Tooltip(
                  message: 'Back',
                  child: Material(
                    color: AppTheme.softSurface,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => Navigator.of(context).maybePop(),
                      child: const SizedBox(
                        width: 40,
                        height: 40,
                        child: Icon(Icons.chevron_left, size: 24, color: AppTheme.textPrimary),
                      ),
                    ),
                  ),
                ),
              )
            : null,
        title: const Text(
          'Cart',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
        ),
      ),
      body: suppliers.isEmpty
          ? const Center(
              child: Text('Your cart is empty.', style: TextStyle(fontSize: 15, color: Color(0xFF6B665E))),
            )
          : ListView(
              padding: const EdgeInsets.only(top: 14, bottom: 16),
              children: [
                for (final s in suppliers) SupplierGroupCard(key: ValueKey(s.id), supplier: s),
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 2, 20, 0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: EdgeInsets.only(top: 1),
                        child: Icon(Icons.info_outline, size: 16, color: Color(0xFF6B665E)),
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Each seller receives a separate order. Prices shown are estimates; '
                          'the seller confirms the final price and sets the delivery charge.',
                          style: TextStyle(fontSize: 12.5, height: 1.45, color: Color(0xFF55514A)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
      bottomNavigationBar: suppliers.isEmpty
          ? null
          : SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: AppTheme.hairline)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              formatMoney(currency, total),
                              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                            ),
                          ),
                          Text(
                            belowMoq > 0
                                ? '$belowMoq product${belowMoq == 1 ? '' : 's'} below minimum order'
                                : '${selected.length} item${selected.length == 1 ? '' : 's'}'
                                    '${sellerCount > 1 ? ' from $sellerCount sellers' : ''}',
                            style: TextStyle(
                              fontSize: 13,
                              color: belowMoq > 0 ? const Color(0xFFB3261E) : const Color(0xFF6B665E),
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
                        backgroundColor: AppTheme.tierHighlight,
                        foregroundColor: AppTheme.textPrimary,
                        disabledBackgroundColor: AppTheme.hairline,
                        elevation: 0,
                        minimumSize: const Size(150, 52),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: const Text('Checkout', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
