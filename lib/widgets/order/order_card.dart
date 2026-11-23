import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:meet_my_app_buyer/core/format.dart';
import 'package:meet_my_app_buyer/models/buyer_order.dart';
import 'package:meet_my_app_buyer/screens/order_detail_screen.dart';
import 'package:meet_my_app_buyer/theme/app_theme.dart';
import 'package:meet_my_app_buyer/widgets/catalog/network_image_box.dart';
import 'package:meet_my_app_buyer/widgets/order/order_status_badge.dart';

class OrderCard extends StatelessWidget {
  final BuyerOrder order;
  const OrderCard({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    final first = order.items.isEmpty ? null : order.items.first;
    final more = order.items.length - 1;
    final date = order.createdAt == null ? '' : DateFormat('d MMM yyyy').format(order.createdAt!);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: order.id, initial: order)),
          ),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE8EAED)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(order.orderNumber,
                          style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
                    ),
                    OrderStatusBadge(status: order.status),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  [order.seller?.displayName ?? 'Seller', if (date.isNotEmpty) date].join('  ·  '),
                  style: const TextStyle(fontSize: 12.5, color: Color(0xFF5F6368)),
                ),
                if (first != null) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: SizedBox(width: 48, height: 48, child: NetworkImageBox(url: first.imageUrl)),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(first.productName, maxLines: 1, overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                            Text(
                              more > 0
                                  ? '${formatQuantity(first.quantity, first.unit)}  ·  and $more more item${more == 1 ? '' : 's'}'
                                  : formatQuantity(first.quantity, first.unit),
                              style: const TextStyle(fontSize: 12.5, color: Color(0xFF5F6368)),
                            ),
                          ],
                        ),
                      ),
                      Text(formatMoney(order.currency, order.total),
                          style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppTheme.textPrimary)),
                    ],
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
