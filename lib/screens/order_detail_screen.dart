import 'package:flutter/material.dart';
import 'package:meet_my_app_buyer/screens/chat_screen.dart';
import 'package:meet_my_app_buyer/models/chat.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:meet_my_app_buyer/core/api/api_client.dart';
import 'package:meet_my_app_buyer/core/format.dart';
import 'package:meet_my_app_buyer/models/buyer_order.dart';
import 'package:meet_my_app_buyer/providers/order_provider.dart';
import 'package:meet_my_app_buyer/screens/product_detail_screen.dart' show StoreAvatar;
import 'package:meet_my_app_buyer/screens/store_screen.dart';
import 'package:meet_my_app_buyer/services/order_service.dart';
import 'package:meet_my_app_buyer/theme/app_theme.dart';
import 'package:meet_my_app_buyer/widgets/auth/login_required.dart';
import 'package:meet_my_app_buyer/widgets/catalog/network_image_box.dart';
import 'package:meet_my_app_buyer/widgets/order/order_status_badge.dart';
import 'package:provider/provider.dart';

final DateFormat _dateTime = DateFormat('d MMM yyyy, h:mm a');

class OrderDetailScreen extends StatelessWidget {
  final String orderId;

  /// List data shown immediately while the latest copy loads.
  final BuyerOrder? initial;

  const OrderDetailScreen({super.key, required this.orderId, this.initial});

  @override
  Widget build(BuildContext context) {
    return LoginRequired(
      title: 'Order',
      message: 'Log in to see this order.',
      child: _OrderDetailView(orderId: orderId, initial: initial),
    );
  }
}

class _OrderDetailView extends StatefulWidget {
  final String orderId;
  final BuyerOrder? initial;
  const _OrderDetailView({required this.orderId, this.initial});

  @override
  State<_OrderDetailView> createState() => _OrderDetailViewState();
}

class _OrderDetailViewState extends State<_OrderDetailView> {
  final _service = OrderService();
  BuyerOrder? _order;
  String? _error;
  bool _loading = false;
  bool _cancelling = false;

  @override
  void initState() {
    super.initState();
    _order = widget.initial;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final order = await _service.getOrder(widget.orderId);
      if (!mounted) return;
      setState(() => _order = order);
      context.read<OrderProvider>().upsert(order);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _cancel() async {
    final reason = await showDialog<String>(context: context, builder: (_) => const _CancelDialog());
    if (reason == null || !mounted) return;
    setState(() => _cancelling = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final order = await context.read<OrderProvider>().cancel(widget.orderId, reason: reason);
      if (!mounted) return;
      setState(() => _order = order);
      messenger.showSnackBar(const SnackBar(content: Text('Order cancelled')));
    } on ApiException catch (e) {
      if (!mounted) return;
      // 409: the seller accepted meanwhile. Show their message and the fresh status.
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Could not cancel'),
          content: Text(e.message),
          actions: [TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('OK'))],
        ),
      );
      if (e.isConflict) _load();
    } finally {
      if (mounted) setState(() => _cancelling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = _order;
    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: AppTheme.primaryGold,
        surfaceTintColor: AppTheme.primaryGold,
        title: Text(order?.orderNumber ?? 'Order',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
      ),
      body: order == null
          ? Center(
              child: _error == null
                  ? const CircularProgressIndicator()
                  : Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_error!, textAlign: TextAlign.center),
                          const SizedBox(height: 12),
                          OutlinedButton(onPressed: _load, child: const Text('Try again')),
                        ],
                      ),
                    ),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(vertical: 10),
                children: [
                  if (_loading)
                    const LinearProgressIndicator(minHeight: 2),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                      child: Text('Could not refresh: $_error',
                          style: const TextStyle(fontSize: 12.5, color: Color(0xFFB3261E))),
                    ),
                  _StatusSection(order: order),
                  _SellerSection(order: order),
                  _ItemsSection(order: order),
                  _DeliverySection(order: order),
                  if (order.canCancel)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          OutlinedButton(
                            onPressed: _cancelling ? null : _cancel,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFFB3261E),
                              side: const BorderSide(color: Color(0xFFF5C2BE)),
                              minimumSize: const Size(0, 46),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            child: _cancelling
                                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                                : const Text('Cancel order', style: TextStyle(fontWeight: FontWeight.w700)),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'You can cancel until the seller accepts the order.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 12, color: Color(0xFF5F6368)),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

// ── Sections ────────────────────────────────────────────────────────────────

class _Card extends StatelessWidget {
  final String? title;
  final List<Widget> children;
  const _Card({this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Text(title!, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
          ],
          ...children,
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  final VoidCallback? onTap;
  const _Row(this.label, this.value, {this.bold = false, this.onTap});

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: bold ? 15 : 13.5,
      fontWeight: bold ? FontWeight.w800 : FontWeight.normal,
      color: onTap != null ? AppTheme.secondaryGold : AppTheme.textPrimary,
    );
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(label,
                style: TextStyle(fontSize: bold ? 15 : 13.5, fontWeight: bold ? FontWeight.w800 : FontWeight.normal,
                    color: bold ? AppTheme.textPrimary : const Color(0xFF5F6368))),
          ),
          const SizedBox(width: 12),
          Flexible(child: Text(value, textAlign: TextAlign.right, style: style)),
        ],
      ),
    );
    return onTap == null ? row : InkWell(onTap: onTap, child: row);
  }
}

class _StatusSection extends StatelessWidget {
  final BuyerOrder order;
  const _StatusSection({required this.order});

  String _message() {
    switch (order.status) {
      case OrderStatus.newOrder:
        return 'Waiting for the seller to review your order and set the delivery charge.';
      case OrderStatus.accepted:
        return order.shipBy != null
            ? 'The seller accepted your order and plans to ship it by ${_formatDate(order.shipBy!)}.'
            : 'The seller accepted your order and is preparing it.';
      case OrderStatus.shipped:
        return 'Your order is on its way.';
      case OrderStatus.delivered:
        return 'Your order was delivered.';
      case OrderStatus.rejected:
        return 'The seller could not accept this order.';
      case OrderStatus.cancelled:
        return order.cancelledBy == 'buyer' ? 'You cancelled this order.' : 'The seller cancelled this order.';
    }
  }

  static String _formatDate(String iso) {
    final d = DateTime.tryParse(iso);
    return d == null ? iso : DateFormat('d MMM yyyy').format(d);
  }

  @override
  Widget build(BuildContext context) {
    final steps = <(String, DateTime?)>[
      ('Placed', order.createdAt),
      if (order.status == OrderStatus.rejected)
        ('Rejected', order.rejectedAt)
      else if (order.status == OrderStatus.cancelled) ...[
        if (order.acceptedAt != null) ('Accepted', order.acceptedAt),
        ('Cancelled', order.cancelledAt),
      ] else ...[
        ('Accepted', order.acceptedAt),
        ('Shipped', order.shippedAt),
        ('Delivered', order.deliveredAt),
      ],
    ];
    final reason = order.status == OrderStatus.rejected ? order.rejectReason : order.cancelReason;

    return _Card(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(order.orderNumber, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            ),
            OrderStatusBadge(status: order.status),
          ],
        ),
        const SizedBox(height: 8),
        Text(_message(), style: const TextStyle(fontSize: 13.5, height: 1.45, color: Color(0xFF3C4043))),
        if (reason != null && (order.status == OrderStatus.rejected || order.status == OrderStatus.cancelled)) ...[
          const SizedBox(height: 8),
          Text('Reason: $reason', style: const TextStyle(fontSize: 13.5, height: 1.45, color: Color(0xFF3C4043))),
        ],
        const SizedBox(height: 12),
        for (var i = 0; i < steps.length; i++)
          _TimelineStep(
            label: steps[i].$1,
            time: steps[i].$2 != null ? _dateTime.format(steps[i].$2!) : null,
            isLast: i == steps.length - 1,
            // The line above a step is filled once that step has happened.
            done: steps[i].$2 != null,
            nextDone: i + 1 < steps.length && steps[i + 1].$2 != null,
          ),
      ],
    );
  }
}

/// One row of the order tracking timeline: a dot, the line joining it to the
/// next step, the step name and when it happened.
class _TimelineStep extends StatelessWidget {
  static const Color _doneColor = Color(0xFF1E6B4A);
  static const Color _todoColor = Color(0xFFDADCE0);

  final String label;
  final String? time;
  final bool isLast;
  final bool done;
  final bool nextDone;

  const _TimelineStep({
    required this.label,
    required this.time,
    required this.isLast,
    required this.done,
    required this.nextDone,
  });

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 22,
            child: Column(
              children: [
                Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: done ? _doneColor : Colors.white,
                    border: Border.all(color: done ? _doneColor : _todoColor, width: 2.5),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 3,
                      margin: const EdgeInsets.symmetric(vertical: 2),
                      decoration: BoxDecoration(
                        color: nextDone ? _doneColor : _todoColor,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 22),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 14.5,
                        height: 1.2,
                        fontWeight: done ? FontWeight.w700 : FontWeight.w500,
                        color: done ? AppTheme.textPrimary : const Color(0xFF80868B),
                      ),
                    ),
                  ),
                  Text(time ?? '-', style: const TextStyle(fontSize: 12.5, height: 1.4, color: Color(0xFF5F6368))),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SellerSection extends StatelessWidget {
  final BuyerOrder order;
  const _SellerSection({required this.order});

  @override
  Widget build(BuildContext context) {
    final seller = order.seller;
    if (seller == null) return const SizedBox.shrink();
    return _Card(
      title: 'Seller',
      children: [
        InkWell(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => StoreScreen(sellerId: seller.id)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                StoreAvatar(name: seller.displayName, logoUrl: seller.logoUrl, size: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(seller.displayName, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
                      Text(seller.isVerified ? 'Verified seller' : 'View store',
                          style: const TextStyle(fontSize: 12.5, color: Color(0xFF5F6368))),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: Color(0xFF80868B)),
              ],
            ),
          ),
        ),
        if (seller.phone != null) ...[
          const SizedBox(height: 4),
          _Row('Phone', seller.phone!, onTap: () {
            Clipboard.setData(ClipboardData(text: seller.phone!));
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(const SnackBar(content: Text('Phone number copied')));
          }),
        ],
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          height: 46,
          child: OutlinedButton.icon(
            onPressed: () => openChatWithStore(
              context,
              sellerId: seller.id,
              about: ChatAttachment.order(ChatOrderCard(
                id: order.id,
                orderNumber: order.orderNumber,
                status: order.status.value,
                currency: order.currency,
                total: order.total,
              )),
            ),
            icon: const Icon(Icons.chat_bubble_outline, size: 18),
            label: const Text('Message seller', style: TextStyle(fontWeight: FontWeight.w700)),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.textPrimary,
              side: const BorderSide(color: AppTheme.hairline, width: 1.5),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
      ],
    );
  }
}

class _ItemsSection extends StatelessWidget {
  final BuyerOrder order;
  const _ItemsSection({required this.order});

  @override
  Widget build(BuildContext context) {
    final c = order.currency;
    final priced = order.status != OrderStatus.newOrder;
    return _Card(
      title: 'Items',
      children: [
        for (final item in order.items)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: SizedBox(width: 52, height: 52, child: NetworkImageBox(url: item.imageUrl)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.productName, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                      if (item.variantLabel != null)
                        Text(item.variantLabel!, style: const TextStyle(fontSize: 12.5, color: Color(0xFF5F6368))),
                      Text(
                        '${formatQuantity(item.quantity, item.unit)} x ${formatMoney(c, item.unitPrice)}',
                        style: const TextStyle(fontSize: 12.5, color: Color(0xFF5F6368)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(formatMoney(c, item.lineTotal), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        const Divider(height: 20),
        _Row('Subtotal', formatMoney(c, order.subtotal)),
        _Row('Delivery charge', priced ? formatMoney(c, order.deliveryCharge) : 'Set by the seller'),
        if (order.discount > 0) _Row('Discount', '- ${formatMoney(c, order.discount)}'),
        _Row(priced ? 'Total' : 'Total so far', formatMoney(c, order.total), bold: true),
        const SizedBox(height: 4),
        const Text('Payment is arranged directly with the seller.',
            style: TextStyle(fontSize: 12, color: Color(0xFF80868B))),
      ],
    );
  }
}

class _DeliverySection extends StatelessWidget {
  final BuyerOrder order;
  const _DeliverySection({required this.order});

  @override
  Widget build(BuildContext context) {
    return _Card(
      title: 'Delivery',
      children: [
        if (order.courier != null) _Row('Courier', order.courier!),
        if (order.trackingNumber != null)
          _Row('Tracking number', order.trackingNumber!, onTap: () {
            Clipboard.setData(ClipboardData(text: order.trackingNumber!));
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(const SnackBar(content: Text('Tracking number copied')));
          }),
        if (order.buyerName != null) _Row('Name', order.buyerName!),
        if (order.buyerPhone != null) _Row('Phone', order.buyerPhone!),
        if (order.buyerCompany != null) _Row('Company', order.buyerCompany!),
        if (order.buyerAddress != null) _Row('Address', order.buyerAddress!),
        if (order.buyerNote != null) _Row('Your note', order.buyerNote!),
      ],
    );
  }
}

class _CancelDialog extends StatefulWidget {
  const _CancelDialog();

  @override
  State<_CancelDialog> createState() => _CancelDialogState();
}

class _CancelDialogState extends State<_CancelDialog> {
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Cancel this order?'),
      content: TextField(
        controller: _reason,
        maxLength: 500,
        maxLines: 3,
        minLines: 1,
        decoration: const InputDecoration(labelText: 'Reason (optional)', border: OutlineInputBorder()),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Keep order')),
        TextButton(
          onPressed: () => Navigator.of(context).pop(_reason.text),
          style: TextButton.styleFrom(foregroundColor: const Color(0xFFB3261E)),
          child: const Text('Cancel order'),
        ),
      ],
    );
  }
}
