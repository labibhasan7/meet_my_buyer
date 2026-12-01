import 'package:meet_my_app_buyer/models/cart_item_model.dart';

/// Cart items from one seller. Each seller gets a separate order.
class CartSupplier {
  final String id;
  final String name;
  final String? logoUrl;
  final bool isVerified;
  final List<CartItem> items;

  CartSupplier({
    required this.id,
    required this.name,
    this.logoUrl,
    this.isVerified = false,
    required this.items,
  });

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  bool get isSelected => items.isNotEmpty && items.every((i) => i.isSelected);

  List<CartItem> get selectedItems => items.where((i) => i.isSelected).toList();

  /// Prices for this seller's selected lines (variations count together).
  CartPricing get pricing => CartPricing(selectedItems);

  double get selectedTotal {
    final items = selectedItems;
    return CartPricing(items).total(items);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'logo_url': logoUrl,
        'is_verified': isVerified,
        'items': items.map((i) => i.toJson()).toList(),
      };

  factory CartSupplier.fromJson(Map<String, dynamic> j) => CartSupplier(
        id: j['id'] as String,
        name: j['name'] as String? ?? 'Seller',
        logoUrl: j['logo_url'] as String?,
        isVerified: j['is_verified'] as bool? ?? false,
        items: (j['items'] as List? ?? const [])
            .whereType<Map>()
            .map((m) => CartItem.fromJson(Map<String, dynamic>.from(m)))
            .toList(),
      );
}
