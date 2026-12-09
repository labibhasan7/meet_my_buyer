import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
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
    bool forYou = false,
    List<String>? anyOf,
  }) async {
    final body = await _client.get('/products', query: {
      if (forYou) 'feed': 'for_you',
      'limit': '$limit',
      'offset': '$offset',
      'seller_id': ?sellerId,
      if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
      'category': ?category,
      if (anyOf != null && anyOf.isNotEmpty) 'q_any': anyOf.join('|'),
    });
    return (body as List)
        .whereType<Map>()
        .map((m) => Product.fromJson(Map<String, dynamic>.from(m)))
        .toList();
  }

  /// Search by photo: the backend asks Gemini what product the photo shows.
  /// List the matches with [listProducts] `anyOf: result.keywords`. Public.
  Future<PhotoSearchResult> describePhoto(XFile photo) async {
    final bytes = await photo.readAsBytes();
    final name = photo.name.isNotEmpty ? photo.name : 'photo.jpg';
    final body = await _client.postFile(
      '/products/image-search',
      http.MultipartFile.fromBytes('file', bytes, filename: name),
    );
    return PhotoSearchResult.fromJson(Map<String, dynamic>.from(body as Map));
  }

  /// Public (no login needed).
  Future<ProductDetail> getProduct(String id) async {
    final body = await _client.get('/products/$id');
    return ProductDetail.fromJson(Map<String, dynamic>.from(body as Map));
  }

  /// Categories that have active products, most products first. Public.
  /// [includeEmpty]: also admin categories with no products yet (pickers).
  Future<List<Category>> listCategories({bool includeEmpty = false}) async {
    final body = await _client.get('/products/categories', query: {if (includeEmpty) 'include_empty': 'true'});
    return (body as List)
        .whereType<Map>()
        .map((m) => Category.fromJson(Map<String, dynamic>.from(m)))
        .where((c) => c.name.isNotEmpty)
        .toList();
  }

  /// Stores of one kind for the Home tabs, verified first. Public.
  Future<List<Store>> listStores(StoreKind kind, {int limit = pageSize, int offset = 0, bool forYou = false}) async {
    final body = await _client.get('/sellers', query: {
      if (forYou) 'feed': 'for_you',
      'type': kind.apiValue,
      'limit': '$limit',
      'offset': '$offset',
    });
    return (body as List).whereType<Map>().map((m) => Store.fromJson(Map<String, dynamic>.from(m))).toList();
  }

  /// Home promo slider banners. Public.
  Future<List<PromoBanner>> listBanners() async {
    final body = await _client.get('/banners');
    return (body as List)
        .whereType<Map>()
        .map((m) => PromoBanner.fromJson(Map<String, dynamic>.from(m)))
        .whereType<PromoBanner>()
        .toList();
  }

  /// A store's public profile. Requires login.
  Future<Store> getStore(String sellerId) async {
    final body = await _client.get('/sellers/$sellerId');
    return Store.fromJson(Map<String, dynamic>.from(body as Map));
  }
}

/// What the backend recognised in a search photo.
class PhotoSearchResult {
  /// e.g. "Leather wallet".
  final String label;

  /// Terms a product name may contain, most specific first.
  final List<String> keywords;

  /// Best matching marketplace category, if any.
  final String? category;

  const PhotoSearchResult({required this.label, required this.keywords, this.category});

  factory PhotoSearchResult.fromJson(Map<String, dynamic> json) => PhotoSearchResult(
        label: (json['label'] as String? ?? '').trim(),
        keywords: (json['keywords'] as List? ?? const []).whereType<String>().toList(),
        category: json['category'] as String?,
      );
}
