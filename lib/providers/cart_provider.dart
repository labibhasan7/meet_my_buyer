import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:meet_my_app_buyer/models/cart_item_model.dart';
import 'package:meet_my_app_buyer/models/cart_supplier_model.dart';
import 'package:meet_my_app_buyer/models/product.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The cart, grouped by seller and saved on this device so it survives an
/// app restart. Adding to the cart doesn't need login; checkout does.
class CartProvider extends ChangeNotifier {
  CartProvider() {
    _load();
  }

  static const String _storageKey = 'cart_v1';

  final List<CartSupplier> _suppliers = [];

  List<CartSupplier> get suppliers => List.unmodifiable(_suppliers);

  bool get isEmpty => _suppliers.isEmpty;

  /// Number of distinct lines in the cart (for the cart badge).
  int get lineCount => _suppliers.fold(0, (n, s) => n + s.items.length);

  int get selectedLineCount => _suppliers.fold(0, (n, s) => n + s.selectedItems.length);

  /// Adds [quantity] of a product (and variation, if it has them).
  /// Adding the same product/variation again increases its quantity.
  void add({
    required ProductDetail product,
    ProductVariant? variant,
    required int quantity,
  }) {
    final line = lineFor(product: product, variant: variant, quantity: quantity);
    if (line == null) return;
    final item = line.items.single;

    var supplier = _supplier(line.id);
    if (supplier == null) {
      supplier = CartSupplier(
        id: line.id,
        name: line.name,
        logoUrl: line.logoUrl,
        isVerified: line.isVerified,
        items: [],
      );
      _suppliers.add(supplier);
    }

    final existing = supplier.items.where((i) => i.id == item.id).firstOrNull;
    if (existing != null) {
      existing.quantity += quantity;
      existing.isSelected = true;
    } else {
      supplier.items.add(item);
    }
    _changed();
  }

  /// One product choice as a seller group with a single line, without
  /// touching the cart (used by Buy Now). Null if it has no store.
  static CartSupplier? lineFor({
    required ProductDetail product,
    ProductVariant? variant,
    required int quantity,
  }) {
    final p = product.summary;
    final sellerId = p.sellerId;
    if (sellerId == null) return null;
    return CartSupplier(
      id: sellerId,
      name: p.seller?.displayName ?? 'Seller',
      logoUrl: p.seller?.logoUrl,
      isVerified: p.seller?.isVerified ?? false,
      items: [
        CartItem(
          productId: p.id,
          variantId: variant?.id,
          name: p.name,
          variantLabel: variant?.label(product.variationTypes),
          imageUrl: variant?.imageUrl ?? p.imageUrl,
          unit: p.unit,
          currency: p.currency,
          moq: p.moq,
          priceTiers: p.priceTiers,
          variantPrice: variant?.price,
          quantity: quantity,
        ),
      ],
    );
  }

  /// Several variations of one product as a single seller group (Buy Now).
  static CartSupplier? linesFor({
    required ProductDetail product,
    required List<({ProductVariant? variant, int quantity})> lines,
  }) {
    CartSupplier? group;
    for (final l in lines) {
      final one = lineFor(product: product, variant: l.variant, quantity: l.quantity);
      if (one == null) return null;
      if (group == null) {
        group = one;
      } else {
        group.items.addAll(one.items);
      }
    }
    return group;
  }

  void setQuantity(CartItem item, int quantity) {
    item.quantity = quantity < 1 ? 1 : quantity;
    _changed();
  }

  void setItemSelected(CartItem item, bool selected) {
    item.isSelected = selected;
    _changed();
  }

  void setSupplierSelected(CartSupplier supplier, bool selected) {
    for (final i in supplier.items) {
      i.isSelected = selected;
    }
    _changed();
  }

  void removeItem(String supplierId, String itemId) {
    final supplier = _supplier(supplierId);
    if (supplier == null) return;
    supplier.items.removeWhere((i) => i.id == itemId);
    if (supplier.items.isEmpty) _suppliers.remove(supplier);
    _changed();
  }

  /// Removes one seller's selected items (after their order was placed).
  void removeSelectedFrom(String supplierId) {
    final supplier = _supplier(supplierId);
    if (supplier == null) return;
    supplier.items.removeWhere((i) => i.isSelected);
    if (supplier.items.isEmpty) _suppliers.remove(supplier);
    _changed();
  }

  void clearCart() {
    _suppliers.clear();
    _changed();
  }

  void clearSelectedItems() {
    for (final s in _suppliers) {
      s.items.removeWhere((i) => i.isSelected);
    }
    _suppliers.removeWhere((s) => s.items.isEmpty);
    _changed();
  }

  CartSupplier? _supplier(String id) => _suppliers.where((s) => s.id == id).firstOrNull;

  void _changed() {
    notifyListeners();
    _save();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null) return;
      final list = jsonDecode(raw) as List;
      final loaded = list
          .whereType<Map>()
          .map((m) => CartSupplier.fromJson(Map<String, dynamic>.from(m)))
          .where((s) => s.items.isNotEmpty)
          .toList();
      // Anything added before loading finished stays on top.
      _suppliers.insertAll(0, loaded.where((s) => _supplier(s.id) == null));
      notifyListeners();
    } catch (e) {
      debugPrint('Could not load saved cart: $e');
    }
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_storageKey, jsonEncode(_suppliers.map((s) => s.toJson()).toList()));
    } catch (e) {
      debugPrint('Could not save cart: $e');
    }
  }
}
