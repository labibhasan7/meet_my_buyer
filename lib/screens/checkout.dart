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

  String get currency => items.first.currency;
  double get total => items.fold(0, (sum, i) => sum + i.subtotal);
}

/// Buyer details + one order per seller. Login is required to get here.
class Checkout extends StatefulWidget {
  const Checkout({super.key});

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

    _groups = [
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
        for (final item in g.items) {
          cart.removeItem(g.supplier.id, item.id);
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
    if (_groups.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Checkout')),
        body: const Center(child: Text('No items selected.')),
      );
    }

    return PopScope(
      canPop: !_placing,
      child: Scaffold(
        backgroundColor: AppTheme.scaffoldBackground,
        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          title: const Text('Checkout', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        ),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 10),
            children: [
              _Section(
                title: 'Your details',
                child: Column(
                  children: [
                    _Field(controller: _name, label: 'Full name', required: true, maxLength: 120,
                        autofill: AutofillHints.name),
                    _Field(controller: _phone, label: 'Phone', required: true, maxLength: 30,
                        keyboard: TextInputType.phone, autofill: AutofillHints.telephoneNumber),
                    _Field(controller: _company, label: 'Company (optional)', maxLength: 120,
                        autofill: AutofillHints.organizationName),
                    _Field(controller: _address, label: 'Delivery address', required: true, maxLength: 300,
                        maxLines: 3, autofill: AutofillHints.fullStreetAddress),
                  ],
                ),
              ),
              for (final g in _groups) _SellerOrderCard(group: g, enabled: !_placing),
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 4, 16, 16),
                child: Text(
                  'Payment is arranged directly with the seller. Each seller reviews your order, '
                  'confirms the price and sets the delivery charge before accepting it.',
                  style: TextStyle(fontSize: 12.5, height: 1.45, color: Color(0xFF5F6368)),
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Color(0xFFE8EAED))),
            ),
            child: SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: _placing ? null : _placeOrders,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryGold,
                  foregroundColor: AppTheme.textPrimary,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: _placing
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(
                        _groups.length == 1 ? 'Place order' : 'Place ${_groups.length} orders',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final Widget child;
  const _Section({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final bool required;
  final int maxLength;
  final int maxLines;
  final TextInputType? keyboard;
  final String? autofill;

  const _Field({
    required this.controller,
    required this.label,
    required this.maxLength,
    this.required = false,
    this.maxLines = 1,
    this.keyboard,
    this.autofill,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextFormField(
        controller: controller,
        maxLength: maxLength,
        maxLines: maxLines,
        minLines: 1,
        keyboardType: maxLines > 1 ? TextInputType.multiline : keyboard,
        autofillHints: autofill == null ? null : [autofill!],
        decoration: InputDecoration(
          labelText: label,
          counterText: '',
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          isDense: true,
        ),
        validator: required ? (v) => (v ?? '').trim().isEmpty ? 'Required' : null : null,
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
    return Container(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StoreAvatar(name: s.name, logoUrl: s.logoUrl, size: 28),
              const SizedBox(width: 10),
              Expanded(
                child: Text('Order from ${s.name}',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (final item in group.items)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: SizedBox(width: 48, height: 48, child: NetworkImageBox(url: item.imageUrl)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.name, maxLines: 2, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                        Text(
                          [
                            if (item.variantLabel != null) item.variantLabel!,
                            '${formatQuantity(item.quantity, item.unit)} x ${formatMoney(item.currency, item.unitPrice)}',
                          ].join('  ·  '),
                          style: const TextStyle(fontSize: 12.5, color: Color(0xFF5F6368)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(formatMoney(item.currency, item.subtotal),
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          const Divider(height: 20),
          _row('Items', formatMoney(group.currency, group.total)),
          _row('Delivery charge', 'Set by the seller'),
          _row('Estimated total', formatMoney(group.currency, group.total), bold: true),
          const SizedBox(height: 10),
          TextField(
            controller: group.note,
            enabled: enabled,
            maxLength: 1000,
            maxLines: 3,
            minLines: 1,
            decoration: InputDecoration(
              labelText: 'Note to seller (optional)',
              counterText: '',
              isDense: true,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value, {bool bold = false}) {
    final style = TextStyle(
      fontSize: bold ? 14.5 : 13.5,
      fontWeight: bold ? FontWeight.w800 : FontWeight.normal,
      color: bold ? AppTheme.textPrimary : const Color(0xFF3C4043),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(value, style: style),
        ],
      ),
    );
  }
}
