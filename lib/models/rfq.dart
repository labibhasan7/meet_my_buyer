/// A buyer's request for quotation, sent to sellers of that category.
class Rfq {
  final String id;
  final String category;
  final String productName;
  final String? imageUrl;
  final int quantity;
  final double targetPrice;
  final bool isOpen;
  final DateTime? createdAt;

  const Rfq({
    required this.id,
    required this.category,
    required this.productName,
    required this.imageUrl,
    required this.quantity,
    required this.targetPrice,
    required this.isOpen,
    required this.createdAt,
  });

  double get targetTotal => targetPrice * quantity;

  factory Rfq.fromJson(Map<String, dynamic> j) => Rfq(
        id: '${j['id']}',
        category: (j['category'] as String?) ?? '',
        productName: (j['product_name'] as String?) ?? '',
        imageUrl: (j['image_url'] as String?)?.trim().isNotEmpty == true ? j['image_url'] as String : null,
        quantity: (j['quantity'] as num?)?.toInt() ?? 0,
        targetPrice: (j['target_price'] as num?)?.toDouble() ?? 0,
        isOpen: j['status'] != 'closed',
        createdAt: DateTime.tryParse('${j['created_at']}')?.toLocal(),
      );
}
