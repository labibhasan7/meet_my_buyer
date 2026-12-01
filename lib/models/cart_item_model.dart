import 'package:meet_my_app_buyer/models/product.dart';

/// One product (or one variation of it) in the cart.
///
/// Prices are a snapshot from when it was added, used for display only. The
/// server prices every order itself, and the order shows its numbers.
///
/// A product's variations count together: the minimum order and the price
/// tier use their combined quantity (see [CartPricing]).
class CartItem {
  final String productId;
  final String? variantId;
  final String name;
  final String? variantLabel;
  final String? imageUrl;
  final String? unit;
  final String currency;
  final int moq;

  /// Tier prices: the quantity decides the price, for every variation.
  final List<PriceTier> priceTiers;

  /// The chosen variation's price; used only when there are no tiers.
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

  /// Unit price when the product's variations add up to [productQuantity].
  double unitPriceFor(int productQuantity) =>
      PriceTier.priceFor(priceTiers, productQuantity) ?? variantPrice ?? 0;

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

/// Prices and minimum orders for items ordered together (one seller's
/// selected lines, or a Buy Now choice). Lines of the same product (its
/// variations) share one minimum order and one price tier, based on their
/// combined quantity: e.g. MOQ 100 is met by 60 Red + 40 Blue.
class CartPricing {
  CartPricing(Iterable<CartItem> items) {
    for (final i in items) {
      _totals[i.productId] = (_totals[i.productId] ?? 0) + i.quantity;
    }
  }

  final Map<String, int> _totals = {};

  /// Combined quantity of [item]'s product. A line that isn't part of the
  /// order (unselected) is shown as if it were added to it.
  int productQuantity(CartItem item) =>
      (_totals[item.productId] ?? 0) + (item.isSelected ? 0 : item.quantity);

  double unitPrice(CartItem item) => item.unitPriceFor(productQuantity(item));

  double subtotal(CartItem item) => unitPrice(item) * item.quantity;

  bool meetsMoq(CartItem item) => productQuantity(item) >= item.moq;

  double total(Iterable<CartItem> items) => items.fold(0, (sum, i) => sum + subtotal(i));

  /// Products (not lines) whose combined quantity is below their minimum.
  int productsBelowMoq(Iterable<CartItem> items) =>
      {for (final i in items) if (!meetsMoq(i)) i.productId}.length;
}
