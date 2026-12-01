import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:meet_my_app_buyer/core/format.dart';
import 'package:meet_my_app_buyer/models/buyer_order.dart';
import 'package:meet_my_app_buyer/screens/order_detail_screen.dart';
import 'package:meet_my_app_buyer/theme/app_theme.dart';
import 'package:meet_my_app_buyer/widgets/catalog/network_image_box.dart';
import 'package:meet_my_app_buyer/widgets/order/order_status_badge.dart';

/// An order in My orders: number, status, seller and date, then the first
/// item in a grey row with the order total.
class OrderCard extends StatelessWidget {
  final BuyerOrder order;
  const OrderCard({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    final first = order.items.isEmpty ? null : order.items.first;
    final more = order.items.length - 1;
    final date = order.createdAt == null ? null : DateFormat('d MMM yyyy').format(order.createdAt!);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: order.id, initial: order)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(order.orderNumber,
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppTheme.textPrimary)),
                          const SizedBox(height: 2),
                          Text(
                            [order.seller?.displayName ?? 'Seller', ?date].join(' · '),
                            style: const TextStyle(fontSize: 13, color: Color(0xFF6B665E)),
                          ),
                        ],
                      ),
                    ),
                    OrderStatusBadge(status: order.status),
                  ],
                ),
                if (first != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: AppTheme.softSurface, borderRadius: BorderRadius.circular(14)),
                    child: Row(
                      children: [
                        Container(
                          width: 54,
                          height: 54,
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
                          clipBehavior: Clip.antiAlias,
                          child: NetworkImageBox(url: first.imageUrl),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(first.productName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppTheme.textPrimary)),
                              Text(
                                more > 0
                                    ? '${formatQuantity(first.quantity, first.unit)} · and $more more item${more == 1 ? '' : 's'}'
                                    : formatQuantity(first.quantity, first.unit),
                                style: const TextStyle(fontSize: 13, color: Color(0xFF6B665E)),
                              ),
                            ],
                          ),
                        ),
                        Text(formatMoney(order.currency, order.total),
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppTheme.textPrimary)),
                      ],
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
