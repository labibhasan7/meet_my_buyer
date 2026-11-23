double _money(Object? v) => v is num ? v.toDouble() : double.tryParse('${v ?? ''}') ?? 0;
String? _str(Object? v) {
  if (v is! String) return null;
  final t = v.trim();
  return t.isEmpty ? null : t;
}

DateTime? _date(Object? v) => v is String ? DateTime.tryParse(v)?.toLocal() : null;

enum OrderStatus {
  newOrder('new', 'New'),
  accepted('accepted', 'Accepted'),
  shipped('shipped', 'Shipped'),
  delivered('delivered', 'Delivered'),
  rejected('rejected', 'Rejected'),
  cancelled('cancelled', 'Cancelled');

  const OrderStatus(this.value, this.label);
  final String value;
  final String label;

  static OrderStatus parse(Object? v) =>
      OrderStatus.values.firstWhere((s) => s.value == v, orElse: () => OrderStatus.newOrder);
}

class OrderSeller {
  final String id;
  final String? companyName;
  final String? logoUrl;
  final String? phone;
  final bool isVerified;

  const OrderSeller({required this.id, this.companyName, this.logoUrl, this.phone, this.isVerified = false});

  String get displayName => companyName ?? 'Seller';

  static OrderSeller? fromJson(Object? raw) {
    if (raw is! Map || raw['id'] is! String) return null;
    return OrderSeller(
      id: raw['id'] as String,
      companyName: _str(raw['company_name']),
      logoUrl: _str(raw['logo_url']),
      phone: _str(raw['phone']),
      isVerified: raw['is_verified'] == true,
    );
  }
}

class OrderLine {
  final String? productId;
  final String productName;
  final String? variantLabel;
  final String? imageUrl;
  final String? unit;
  final int quantity;
  final double unitPrice;
  final double lineTotal;

  const OrderLine({
    required this.productId,
    required this.productName,
    required this.variantLabel,
    required this.imageUrl,
    required this.unit,
    required this.quantity,
    required this.unitPrice,
    required this.lineTotal,
  });

  factory OrderLine.fromJson(Map<String, dynamic> j) => OrderLine(
        productId: _str(j['product_id']),
        productName: _str(j['product_name']) ?? 'Product',
        variantLabel: _str(j['variant_label']),
        imageUrl: _str(j['image_url']),
        unit: _str(j['unit']),
        quantity: (j['quantity'] as num?)?.toInt() ?? 0,
        unitPrice: _money(j['unit_price']),
        lineTotal: _money(j['line_total']),
      );
}

/// An order as the buyer sees it (POST/GET /buyer/orders). Money comes from
/// the server as strings and is the source of truth.
class BuyerOrder {
  final String id;
  final String orderNumber;
  final OrderStatus status;
  final String currency;
  final double subtotal;
  final double deliveryCharge;
  final double discount;
  final double total;
  final String? buyerName;
  final String? buyerPhone;
  final String? buyerCompany;
  final String? buyerAddress;
  final String? buyerNote;
  final String? shipBy;
  final String? courier;
  final String? trackingNumber;
  final String? rejectReason;
  final String? cancelReason;
  final String? cancelledBy;
  final DateTime? createdAt;
  final DateTime? acceptedAt;
  final DateTime? shippedAt;
  final DateTime? deliveredAt;
  final DateTime? rejectedAt;
  final DateTime? cancelledAt;
  final OrderSeller? seller;
  final List<OrderLine> items;

  const BuyerOrder({
    required this.id,
    required this.orderNumber,
    required this.status,
    required this.currency,
    required this.subtotal,
    required this.deliveryCharge,
    required this.discount,
    required this.total,
    this.buyerName,
    this.buyerPhone,
    this.buyerCompany,
    this.buyerAddress,
    this.buyerNote,
    this.shipBy,
    this.courier,
    this.trackingNumber,
    this.rejectReason,
    this.cancelReason,
    this.cancelledBy,
    this.createdAt,
    this.acceptedAt,
    this.shippedAt,
    this.deliveredAt,
    this.rejectedAt,
    this.cancelledAt,
    this.seller,
    this.items = const [],
  });

  /// The buyer may cancel only until the seller accepts.
  bool get canCancel => status == OrderStatus.newOrder;

  factory BuyerOrder.fromJson(Map<String, dynamic> j) => BuyerOrder(
        id: j['id'] as String,
        orderNumber: _str(j['order_number']) ?? '',
        status: OrderStatus.parse(j['status']),
        currency: _str(j['currency']) ?? 'BDT',
        subtotal: _money(j['subtotal']),
        deliveryCharge: _money(j['delivery_charge']),
        discount: _money(j['discount']),
        total: _money(j['total']),
        buyerName: _str(j['buyer_name']),
        buyerPhone: _str(j['buyer_phone']),
        buyerCompany: _str(j['buyer_company']),
        buyerAddress: _str(j['buyer_address']),
        buyerNote: _str(j['buyer_note']),
        shipBy: _str(j['ship_by']),
        courier: _str(j['courier']),
        trackingNumber: _str(j['tracking_number']),
        rejectReason: _str(j['reject_reason']),
        cancelReason: _str(j['cancel_reason']),
        cancelledBy: _str(j['cancelled_by']),
        createdAt: _date(j['created_at']),
        acceptedAt: _date(j['accepted_at']),
        shippedAt: _date(j['shipped_at']),
        deliveredAt: _date(j['delivered_at']),
        rejectedAt: _date(j['rejected_at']),
        cancelledAt: _date(j['cancelled_at']),
        seller: OrderSeller.fromJson(j['seller']),
        items: (j['items'] as List?)
                ?.whereType<Map>()
                .map((m) => OrderLine.fromJson(Map<String, dynamic>.from(m)))
                .toList() ??
            const [],
      );
}
