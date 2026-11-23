import 'package:flutter/material.dart';
import 'package:meet_my_app_buyer/core/format.dart';
import 'package:meet_my_app_buyer/models/buyer_order.dart';
import 'package:meet_my_app_buyer/screens/navbar.dart';
import 'package:meet_my_app_buyer/screens/profile_screen.dart';
import 'package:meet_my_app_buyer/theme/app_theme.dart';

/// Outcome of placing one seller's order.
class OrderResult {
  final String sellerName;
  final BuyerOrder? order;
  final String? error;

  const OrderResult.placed(this.sellerName, BuyerOrder this.order) : error = null;
  const OrderResult.failed(this.sellerName, String this.error) : order = null;

  bool get ok => order != null;
}

/// Shown after checkout: order numbers for placed orders, and the reason for
/// any that failed (those items stay in the cart).
class OrderPlacedScreen extends StatelessWidget {
  final List<OrderResult> results;
  const OrderPlacedScreen({super.key, required this.results});

  void _goToTab(BuildContext context, int tab) {
    MainScreen.selectedTab.value = tab;
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final placed = results.where((r) => r.ok).toList();
    final failed = results.where((r) => !r.ok).toList();

    final String title;
    if (failed.isEmpty) {
      title = placed.length == 1 ? 'Order placed' : '${placed.length} orders placed';
    } else if (placed.isEmpty) {
      title = results.length == 1 ? 'Order not placed' : 'Orders not placed';
    } else {
      title = '${placed.length} of ${results.length} orders placed';
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (placed.isNotEmpty) ...[
            const Text(
              'The seller will review your order, confirm the price and delivery charge, '
              'and accept it. You can cancel an order until it is accepted.',
              style: TextStyle(fontSize: 13.5, height: 1.5, color: Color(0xFF3C4043)),
            ),
            const SizedBox(height: 16),
            for (final r in placed) _PlacedTile(result: r),
          ],
          if (failed.isNotEmpty) ...[
            const SizedBox(height: 8),
            const Text(
              'These items are still in your cart:',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            for (final r in failed)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFDECEA),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r.sellerName, style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(r.error!, style: const TextStyle(fontSize: 13, height: 1.4, color: Color(0xFFB3261E))),
                  ],
                ),
              ),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _goToTab(context, failed.isNotEmpty ? MainScreen.cartTab : MainScreen.homeTab),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.textPrimary,
                    minimumSize: const Size(0, 46),
                    side: const BorderSide(color: Color(0xFFDADCE0)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: Text(failed.isNotEmpty ? 'Back to cart' : 'Continue shopping',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
              if (placed.isNotEmpty) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      ProfileScreen.selectedSection.value = ProfileScreen.ordersSection;
                      _goToTab(context, MainScreen.profileTab);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryGold,
                      foregroundColor: AppTheme.textPrimary,
                      elevation: 0,
                      minimumSize: const Size(0, 46),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text('View my orders', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _PlacedTile extends StatelessWidget {
  final OrderResult result;
  const _PlacedTile({required this.result});

  @override
  Widget build(BuildContext context) {
    final o = result.order!;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFE8EAED)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(o.orderNumber, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(o.seller?.displayName ?? result.sellerName,
                    style: const TextStyle(fontSize: 13, color: Color(0xFF5F6368))),
                Text(
                  '${o.items.length} item${o.items.length == 1 ? '' : 's'}  ·  delivery charge to be set',
                  style: const TextStyle(fontSize: 12.5, color: Color(0xFF5F6368)),
                ),
              ],
            ),
          ),
          Text(formatMoney(o.currency, o.total), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
