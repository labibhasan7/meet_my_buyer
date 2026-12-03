import 'dart:async';

import 'package:flutter/material.dart';
import 'package:meet_my_app_buyer/core/api/api_client.dart';
import 'package:meet_my_app_buyer/core/format.dart';
import 'package:meet_my_app_buyer/models/buyer_details.dart';
import 'package:meet_my_app_buyer/models/cart_item_model.dart';
import 'package:meet_my_app_buyer/models/cart_supplier_model.dart';
import 'package:meet_my_app_buyer/providers/auth_provider.dart';
import 'package:meet_my_app_buyer/providers/cart_provider.dart';
import 'package:meet_my_app_buyer/providers/order_provider.dart';
import 'package:meet_my_app_buyer/screens/order_placed_screen.dart';
import 'package:meet_my_app_buyer/screens/product_detail_screen.dart' show StoreAvatar;
import 'package:meet_my_app_buyer/services/order_service.dart';
import 'package:meet_my_app_buyer/theme/app_theme.dart';
import 'package:meet_my_app_buyer/widgets/catalog/network_image_box.dart';
import 'package:provider/provider.dart';

/// One seller's part of this checkout: a snapshot of the selected items.
class _SellerGroup {
  final CartSupplier supplier;
  final List<CartItem> items;
  final TextEditingController note = TextEditingController();

  _SellerGroup(this.supplier, this.items);

  /// Variations of a product count together for its price tier.
  late final CartPricing pricing = CartPricing(items);

  String get currency => items.first.currency;
  double get total => pricing.total(items);
}

/// Buyer details + one order per seller. Login is required to get here.
class Checkout extends StatefulWidget {
  /// Buy Now: order just this (not from the cart; the cart is left alone).
  /// Null: order the cart's selected items.
  final CartSupplier? buyNow;

  const Checkout({super.key, this.buyNow});

  @override
  State<Checkout> createState() => _CheckoutState();
}

class _CheckoutState extends State<Checkout> {
  final _orders = OrderService();
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _company = TextEditingController();
  final _address = TextEditingController();

  late final List<_SellerGroup> _groups;
  Timer? _checkoutDebounce;
  bool _placing = false;

  @override
  void initState() {
    super.initState();
    final saved = context.read<AuthProvider>().buyerDetails;
    _name.text = saved.name;
    _phone.text = saved.phone;
    _company.text = saved.company;
    _address.text = saved.address;

    final buyNow = widget.buyNow;
    _groups = buyNow != null
        ? [_SellerGroup(buyNow, buyNow.items)]
        : [
            for (final s in context.read<CartProvider>().suppliers)
              if (s.selectedItems.isNotEmpty) _SellerGroup(s, s.selectedItems),
          ];
    _reportCheckouts();
    for (final c in [_name, _phone, _company]) {
      c.addListener(_onDetailsChanged);
    }
  }

  @override
  void dispose() {
    _checkoutDebounce?.cancel();
    // Leaving checkout: sellers whose order wasn't placed see an incomplete
    // order now (placed ones are already closed on the server, so unaffected).
    unawaited(_orders.leaveCheckout([for (final g in _groups) g.supplier.id]));
    for (final c in [_name, _phone, _company, _address]) {
      c.dispose();
    }
    for (final g in _groups) {
      g.note.dispose();
    }
    super.dispose();
  }

  BuyerDetails get _details => BuyerDetails(
        name: _name.text,
        phone: _phone.text,
        company: _company.text,
        address: _address.text,
      );

  /// Lets each seller see the started checkout. Never blocks the buyer.
  void _reportCheckouts() {
    final buyer = _details;
    for (final g in _groups) {
      unawaited(_orders.startCheckout(sellerId: g.supplier.id, items: g.items, buyer: buyer));
    }
  }

  void _onDetailsChanged() {
    _checkoutDebounce?.cancel();
    _checkoutDebounce = Timer(const Duration(seconds: 2), () {
      if (mounted && !_placing) _reportCheckouts();
    });
  }

  Future<void> _placeOrders() async {
    if (_placing || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    _checkoutDebounce?.cancel();
    setState(() => _placing = true);

    final buyer = _details;
    final auth = context.read<AuthProvider>();
    final cart = context.read<CartProvider>();
    final orderList = context.read<OrderProvider>();

    // Remember the details for next time; failure here must not block ordering.
    unawaited(auth.saveBuyerDetails(buyer));

    final results = <OrderResult>[];
    for (final g in _groups) {
      try {
        final order = await _orders.placeOrder(
          sellerId: g.supplier.id,
          buyer: buyer,
          items: g.items,
          note: g.note.text,
        );
        results.add(OrderResult.placed(g.supplier.name, order));
        orderList.upsert(order);
        // Ordered cart lines leave the cart; Buy Now never used the cart.
        if (widget.buyNow == null) {
          for (final item in g.items) {
            cart.removeItem(g.supplier.id, item.id);
          }
        }
      } on ApiException catch (e) {
        results.add(OrderResult.failed(g.supplier.name, _failureMessage(e)));
        // Signed out (expired session): no point trying the other sellers.
        if (e.isUnauthorized) break;
      } catch (e) {
        results.add(OrderResult.failed(g.supplier.name, e.toString()));
      }
    }

    if (!mounted) return;
    setState(() => _placing = false);
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => OrderPlacedScreen(results: results)),
    );
  }

  String _failureMessage(ApiException e) {
    if (e.statusCode == null) {
      // Network problem: the order may or may not have reached the server.
      return '${e.message} Check My Orders before trying again, so you do not order twice.';
    }
    if (e.isUnauthorized) return 'Your login expired. Log in again and retry from your cart.';
    return e.message;
  }

  @override
  Widget build(BuildContext context) {
    final appBar = AppBar(
      backgroundColor: AppTheme.primaryGold,
      surfaceTintColor: AppTheme.primaryGold,
      centerTitle: true,
      automaticallyImplyLeading: false,
      leadingWidth: 64,
      leading: Center(
        child: Tooltip(
          message: 'Back',
          child: Material(
            color: AppTheme.softSurface,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: _placing ? null : () => Navigator.of(context).maybePop(),
              child: const SizedBox(
                width: 40,
                height: 40,
                child: Icon(Icons.chevron_left, size: 24, color: AppTheme.textPrimary),
              ),
            ),
          ),
        ),
      ),
      title: const Text(
        'Checkout',
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
      ),
    );

    if (_groups.isEmpty) {
      return Scaffold(
        backgroundColor: AppTheme.softSurface,
        appBar: appBar,
        body: const Center(child: Text('No items selected.')),
      );
    }

    return PopScope(
      canPop: !_placing,
      child: Scaffold(
        backgroundColor: AppTheme.softSurface,
        appBar: appBar,
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            children: [
              _Card(
                children: [
                  const _CardTitle('Your details'),
                  const SizedBox(height: 14),
                  _Field(controller: _name, label: 'Full name', required: true, maxLength: 120,
                      autofill: AutofillHints.name),
                  _Field(controller: _phone, label: 'Phone', required: true, maxLength: 30,
                      keyboard: TextInputType.phone, autofill: AutofillHints.telephoneNumber),
                  _Field(controller: _company, label: 'Company (optional)', maxLength: 120,
                      autofill: AutofillHints.organizationName),
                  _Field(controller: _address, label: 'Delivery address', required: true, maxLength: 300,
                      maxLines: 3, autofill: AutofillHints.fullStreetAddress, last: true),
                ],
              ),
              for (final g in _groups) _SellerOrderCard(group: g, enabled: !_placing),
              const Padding(
                padding: EdgeInsets.fromLTRB(4, 2, 4, 0),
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
                        'Payment is arranged directly with the seller. Each seller reviews your order, '
                        'confirms the price and sets the delivery charge before accepting it.',
                        style: TextStyle(fontSize: 12.5, height: 1.45, color: Color(0xFF55514A)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
            color: Colors.white,
            child: SizedBox(
              height: 54,
              child: ElevatedButton(
                onPressed: _placing ? null : _placeOrders,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.tierHighlight,
                  foregroundColor: AppTheme.textPrimary,
                  disabledBackgroundColor: AppTheme.hairline,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: _placing
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.2))
                    : Text(
                        _groups.length == 1 ? 'Place order' : 'Place ${_groups.length} orders',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

const Color _muted = Color(0xFF6B665E);

/// White rounded section card.
class _Card extends StatelessWidget {
  final List<Widget> children;
  const _Card({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
    );
  }
}

class _CardTitle extends StatelessWidget {
  final String text;
  const _CardTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(text, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppTheme.textPrimary));
  }
}

/// Rounded input with its label above it.
InputDecoration _inputDecoration() {
  OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: c, width: w),
      );
  return InputDecoration(
    counterText: '',
    isDense: true,
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
    border: border(AppTheme.hairline),
    enabledBorder: border(AppTheme.hairline),
    focusedBorder: border(AppTheme.secondaryGold, 1.5),
    errorBorder: border(const Color(0xFFB3261E)),
    focusedErrorBorder: border(const Color(0xFFB3261E), 1.5),
  );
}

class _Field extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final bool required;
  final int maxLength;
  final int maxLines;
  final TextInputType? keyboard;
  final String? autofill;
  final bool last;

  const _Field({
    required this.controller,
    required this.label,
    required this.maxLength,
    this.required = false,
    this.maxLines = 1,
    this.keyboard,
    this.autofill,
    this.last = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
          const SizedBox(height: 8),
          TextFormField(
            controller: controller,
            maxLength: maxLength,
            maxLines: maxLines,
            minLines: 1,
            keyboardType: maxLines > 1 ? TextInputType.multiline : keyboard,
            autofillHints: autofill == null ? null : [autofill!],
            style: const TextStyle(fontSize: 15, color: AppTheme.textPrimary),
            decoration: _inputDecoration(),
            validator: required ? (v) => (v ?? '').trim().isEmpty ? 'Required' : null : null,
          ),
        ],
      ),
    );
  }
}

class _SellerOrderCard extends StatelessWidget {
  final _SellerGroup group;
  final bool enabled;
  const _SellerOrderCard({required this.group, required this.enabled});

  @override
  Widget build(BuildContext context) {
    final s = group.supplier;
    return _Card(
      children: [
        Row(
          children: [
            StoreAvatar(name: s.name, logoUrl: s.logoUrl, size: 36),
            const SizedBox(width: 12),
            Expanded(child: _CardTitle('Order from ${s.name}')),
          ],
        ),
        const SizedBox(height: 14),
        for (final item in group.items)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: AppTheme.softSurface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.hairline),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: NetworkImageBox(url: item.imageUrl),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 2),
                      Text(
                        [
                          if (item.variantLabel != null && item.variantLabel!.isNotEmpty) item.variantLabel!,
                          '${formatQuantity(item.quantity, item.unit)} × ${formatMoney(item.currency, group.pricing.unitPrice(item))}',
                        ].join(' · '),
                        style: const TextStyle(fontSize: 12.5, color: _muted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(formatMoney(item.currency, group.pricing.subtotal(item)),
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
        Container(
          margin: const EdgeInsets.only(top: 2),
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          decoration: BoxDecoration(color: AppTheme.softSurface, borderRadius: BorderRadius.circular(14)),
          child: Column(
            children: [
              _row('Items', formatMoney(group.currency, group.total)),
              _row('Delivery charge', 'Set by the seller', valueBold: false),
              const Divider(height: 18, color: AppTheme.hairline),
              _row('Estimated total', formatMoney(group.currency, group.total), total: true),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Text('Note to seller (optional)',
            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
        const SizedBox(height: 8),
        TextField(
          controller: group.note,
          enabled: enabled,
          maxLength: 1000,
          maxLines: 3,
          minLines: 2,
          style: const TextStyle(fontSize: 15),
          decoration: _inputDecoration(),
        ),
      ],
    );
  }

  Widget _row(String label, String value, {bool total = false, bool valueBold = true}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: total ? 15.5 : 13.5,
                fontWeight: total ? FontWeight.w800 : FontWeight.normal,
                color: total ? AppTheme.textPrimary : _muted,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: total ? 18 : 13.5,
              fontWeight: total ? FontWeight.w800 : (valueBold ? FontWeight.w700 : FontWeight.w500),
              color: AppTheme.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
