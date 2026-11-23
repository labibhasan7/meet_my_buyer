import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:meet_my_app_buyer/models/product.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Products the buyer saved for later, kept on this device (the backend has
/// no wishlist). Prices are a snapshot; the product page shows current ones.
class WishlistProvider extends ChangeNotifier {
  WishlistProvider() {
    _load();
  }

  static const String _storageKey = 'wishlist_v1';

  final List<Product> _items = [];

  List<Product> get items => List.unmodifiable(_items);
  bool get isEmpty => _items.isEmpty;

  bool contains(String productId) => _items.any((p) => p.id == productId);

  /// Returns true if the product is now in the wishlist.
  bool toggle(Product product) {
    final removed = contains(product.id);
    if (removed) {
      _items.removeWhere((p) => p.id == product.id);
    } else {
      _items.insert(0, product);
    }
    notifyListeners();
    _save();
    return !removed;
  }

  Future<void> _load() async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(_storageKey);
      if (raw == null) return;
      final saved = (jsonDecode(raw) as List)
          .whereType<Map>()
          .map((m) => Product.fromJson(Map<String, dynamic>.from(m)))
          .where((p) => !contains(p.id));
      // Anything saved before loading finished stays on top.
      _items.addAll(saved);
      notifyListeners();
    } catch (e) {
      debugPrint('Could not load saved wishlist: $e');
    }
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_storageKey, jsonEncode(_items.map((p) => p.toJson()).toList()));
    } catch (e) {
      debugPrint('Could not save wishlist: $e');
    }
  }
}
