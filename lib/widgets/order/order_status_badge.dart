import 'package:flutter/material.dart';
import 'package:meet_my_app_buyer/theme/app_theme.dart';
import 'package:meet_my_app_buyer/models/buyer_order.dart';

class OrderStatusBadge extends StatelessWidget {
  final OrderStatus status;
  const OrderStatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (status) {
      OrderStatus.newOrder => (AppTheme.priceSurface, AppTheme.priceText),
      OrderStatus.accepted => (const Color(0xFFE8F0FE), const Color(0xFF1967D2)),
      OrderStatus.shipped => (const Color(0xFFF3E8FD), const Color(0xFF8430CE)),
      OrderStatus.delivered => (const Color(0xFFE6F4EA), const Color(0xFF137333)),
      OrderStatus.rejected || OrderStatus.cancelled => (const Color(0xFFF1F3F4), const Color(0xFF5F6368)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
      child: Text(status.label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: fg)),
    );
  }
}
