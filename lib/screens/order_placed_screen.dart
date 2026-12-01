import 'package:flutter/material.dart';
import 'package:meet_my_app_buyer/core/format.dart';
import 'package:meet_my_app_buyer/models/buyer_order.dart';
import 'package:meet_my_app_buyer/screens/navbar.dart';
import 'package:meet_my_app_buyer/screens/product_detail_screen.dart' show StoreAvatar;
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
    final allFailed = placed.isEmpty;

    final String title;
    if (failed.isEmpty) {
      title = placed.length == 1 ? 'Order placed' : '${placed.length} orders placed';
    } else if (allFailed) {
      title = results.length == 1 ? 'Order not placed' : 'Orders not placed';
    } else {
      title = '${placed.length} of ${results.length} orders placed';
    }

    return PopScope(
      // Back goes home (or to the cart when something failed), not to checkout.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goToTab(context, failed.isNotEmpty ? MainScreen.cartTab : MainScreen.homeTab);
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 48, 20, 24),
            children: [
              Center(child: _StatusBadge(success: !allFailed)),
              const SizedBox(height: 18),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
              ),
              const SizedBox(height: 10),
              Text(
                allFailed
                    ? 'Nothing was ordered. Your items are still in your cart.'
                    : 'The seller will review your order, confirm the price and delivery charge, '
                        'and accept it. You can cancel an order until it is accepted.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, height: 1.5, color: Color(0xFF55514A)),
              ),
              const SizedBox(height: 24),
              for (final r in placed) _PlacedTile(result: r),
              if (failed.isNotEmpty) ...[
                if (placed.isNotEmpty) const SizedBox(height: 8),
                const Text(
                  'Still in your cart',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                ),
                const SizedBox(height: 10),
                for (final r in failed) _FailedTile(result: r),
              ],
            ],
          ),
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () =>
                        _goToTab(context, failed.isNotEmpty ? MainScreen.cartTab : MainScreen.homeTab),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.textPrimary,
                      backgroundColor: Colors.white,
                      minimumSize: const Size(0, 54),
                      side: const BorderSide(color: AppTheme.hairline, width: 1.5),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: Text(
                      failed.isNotEmpty ? 'Back to cart' : 'Continue shopping',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                    ),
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
                        backgroundColor: AppTheme.tierHighlight,
                        foregroundColor: AppTheme.textPrimary,
                        elevation: 0,
                        minimumSize: const Size(0, 54),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: const Text('View my orders', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Check mark in a yellow circle with a soft ring (or a cross when nothing
/// was ordered).
class _StatusBadge extends StatelessWidget {
  final bool success;
  const _StatusBadge({required this.success});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 88,
      height: 88,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: success ? const Color(0xFFFCF1C4) : const Color(0xFFFBE4E1),
        shape: BoxShape.circle,
      ),
      child: Container(
        width: 60,
        height: 60,
        decoration: BoxDecoration(
          color: success ? AppTheme.tierHighlight : const Color(0xFFF2B8B0),
          shape: BoxShape.circle,
        ),
        child: Icon(success ? Icons.check : Icons.close, size: 30, color: AppTheme.textPrimary),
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
    final seller = o.seller?.displayName ?? result.sellerName;
    final count = o.items.length;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(color: AppTheme.softSurface, borderRadius: BorderRadius.circular(18)),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(o.orderNumber,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppTheme.textPrimary)),
              ),
              Text(formatMoney(o.currency, o.total),
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppTheme.textPrimary)),
            ],
          ),
          const Divider(height: 24, color: AppTheme.hairline),
          Row(
            children: [
              StoreAvatar(name: seller, logoUrl: o.seller?.logoUrl, size: 36),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(seller,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
                    Text(
                      '$count item${count == 1 ? '' : 's'} · delivery charge to be set',
                      style: const TextStyle(fontSize: 12.5, color: Color(0xFF6B665E)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FailedTile extends StatelessWidget {
  final OrderResult result;
  const _FailedTile({required this.result});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: const Color(0xFFFDECEA), borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(result.sellerName, style: const TextStyle(fontWeight: FontWeight.w800, color: AppTheme.textPrimary)),
          const SizedBox(height: 4),
          Text(result.error!, style: const TextStyle(fontSize: 13, height: 1.4, color: Color(0xFFB3261E))),
        ],
      ),
    );
  }
}
