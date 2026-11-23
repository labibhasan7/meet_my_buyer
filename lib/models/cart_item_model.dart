import 'package:meet_my_app_buyer/models/product.dart';

/// One product (or one variation of it) in the cart.
///
/// Prices are a snapshot from when it was added, used for display only. The
/// server prices every order itself (tier price for the quantity, or the
/// variant price), and checkout shows the server's numbers.
class CartItem {
  final String productId;
  final String? variantId;
  final String name;
  final String? variantLabel;
  final String? imageUrl;
  final String? unit;
  final String currency;
  final int moq;

  /// Tier prices (products without variations).
  final List<PriceTier> priceTiers;

  /// Flat price of the chosen variation (products with variations).
  final double? variantPrice;

  int quantity;
  bool isSelected;

  CartItem({
    required this.productId,
    required this.variantId,
    required this.name,
    required this.variantLabel,
    required this.imageUrl,
    required this.unit,
    required this.currency,
    required this.moq,
    required this.priceTiers,
    required this.variantPrice,
    required this.quantity,
    this.isSelected = true,
  });

  /// Unique per product + variation.
  String get id => variantId == null ? productId : '$productId:$variantId';

  double get unitPrice => variantPrice ?? PriceTier.priceFor(priceTiers, quantity) ?? 0;

  double get subtotal => unitPrice * quantity;

  bool get meetsMoq => quantity >= moq;

  /// Body item for POST /buyer/orders and /buyer/checkouts.
  Map<String, dynamic> toOrderItem() => {
        'product_id': productId,
        'variant_id': ?variantId,
        'quantity': quantity,
      };

  Map<String, dynamic> toJson() => {
        'product_id': productId,
        'variant_id': variantId,
        'name': name,
        'variant_label': variantLabel,
        'image_url': imageUrl,
        'unit': unit,
        'currency': currency,
        'moq': moq,
        'price_tiers': priceTiers.map((t) => t.toJson()).toList(),
        'variant_price': variantPrice,
        'quantity': quantity,
        'is_selected': isSelected,
      };

  factory CartItem.fromJson(Map<String, dynamic> j) => CartItem(
        productId: j['product_id'] as String,
        variantId: j['variant_id'] as String?,
        name: j['name'] as String? ?? '',
        variantLabel: j['variant_label'] as String?,
        imageUrl: j['image_url'] as String?,
        unit: j['unit'] as String?,
        currency: j['currency'] as String? ?? 'BDT',
        moq: (j['moq'] as num?)?.toInt() ?? 1,
        priceTiers: PriceTier.listFrom(j['price_tiers']),
        variantPrice: (j['variant_price'] as num?)?.toDouble(),
        quantity: (j['quantity'] as num?)?.toInt() ?? 1,
        isSelected: j['is_selected'] as bool? ?? true,
      );
}
