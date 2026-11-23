import 'package:meet_my_app_buyer/core/api/api_client.dart';
import 'package:meet_my_app_buyer/models/product.dart';
import 'package:meet_my_app_buyer/models/store.dart';

/// Marketplace browsing: products, categories and store pages.
class CatalogService {
  CatalogService({ApiClient? client}) : _client = client ?? ApiClient();

  static const int pageSize = 20;

  final ApiClient _client;

  /// Active products, newest first. Public (no login needed).
  Future<List<Product>> listProducts({
    int limit = pageSize,
    int offset = 0,
    String? sellerId,
    String? query,
    String? category,
  }) async {
    final body = await _client.get('/products', query: {
      'limit': '$limit',
      'offset': '$offset',
      'seller_id': ?sellerId,
      if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
      'category': ?category,
    });
    return (body as List)
        .whereType<Map>()
        .map((m) => Product.fromJson(Map<String, dynamic>.from(m)))
        .toList();
  }

  /// Public (no login needed).
  Future<ProductDetail> getProduct(String id) async {
    final body = await _client.get('/products/$id');
    return ProductDetail.fromJson(Map<String, dynamic>.from(body as Map));
  }

  /// Categories that have active products, most products first. Public.
  Future<List<Category>> listCategories() async {
    final body = await _client.get('/products/categories');
    return (body as List)
        .whereType<Map>()
        .map((m) => Category.fromJson(Map<String, dynamic>.from(m)))
        .where((c) => c.name.isNotEmpty)
        .toList();
  }

  /// A store's public profile. Requires login.
  Future<Store> getStore(String sellerId) async {
    final body = await _client.get('/sellers/$sellerId');
    return Store.fromJson(Map<String, dynamic>.from(body as Map));
  }
}
