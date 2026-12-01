import 'package:meet_my_app_buyer/core/format.dart';

double _toDouble(Object? v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;
double? _toDoubleOrNull(Object? v) => v == null ? null : _toDouble(v);
int _toInt(Object? v, [int fallback = 0]) => v is num ? v.toInt() : int.tryParse('$v') ?? fallback;
int? _toIntOrNull(Object? v) => v == null ? null : _toInt(v);
String? _str(Object? v) {
  if (v is! String) return null;
  final t = v.trim();
  return t.isEmpty ? null : t;
}

/// One quantity-based price step: buying at least [minQty] costs [price] each.
class PriceTier {
  final int minQty;
  final int? maxQty;
  final double price;

  const PriceTier({required this.minQty, this.maxQty, required this.price});

  factory PriceTier.fromJson(Map<String, dynamic> j) => PriceTier(
        minQty: _toInt(j['min_qty'], 1),
        maxQty: _toIntOrNull(j['max_qty']),
        price: _toDouble(j['price']),
      );

  Map<String, dynamic> toJson() => {'min_qty': minQty, 'max_qty': maxQty, 'price': price};

  /// Same rule as the server: the tier with the highest min_qty that [qty]
  /// reaches; below every tier, the lowest tier.
  static double? priceFor(List<PriceTier> tiers, int qty) {
    if (tiers.isEmpty) return null;
    final sorted = [...tiers]..sort((a, b) => a.minQty.compareTo(b.minQty));
    PriceTier chosen = sorted.first;
    for (final t in sorted) {
      if (qty >= t.minQty) chosen = t;
    }
    return chosen.price;
  }

  static List<PriceTier> listFrom(Object? raw) {
    if (raw is! List) return const [];
    final tiers = raw.whereType<Map>().map((m) => PriceTier.fromJson(Map<String, dynamic>.from(m))).toList();
    tiers.sort((a, b) => a.minQty.compareTo(b.minQty));
    return tiers;
  }
}

/// "1–10 pcs", "50 pcs" or "61+ pcs" for tier [i] of sorted [tiers]. The last
/// tier is always open-ended ("61+"): any larger order gets its price. A
/// tier without a max runs up to the next tier's minimum.
String tierRangeLabel(List<PriceTier> tiers, int i, String? unit) {
  final t = tiers[i];
  final u = shortUnit(unit);
  if (i == tiers.length - 1) return '${t.minQty}+ $u';
  final max = t.maxQty ?? tiers[i + 1].minQty - 1;
  if (max <= t.minQty) return '${t.minQty} $u';
  return '${t.minQty}–$max $u';
}

/// Public store summary embedded in product responses.
class SellerSummary {
  final String id;
  final String? companyName;
  final String? logoUrl;
  final bool isVerified;

  const SellerSummary({required this.id, this.companyName, this.logoUrl, this.isVerified = false});

  String get displayName => companyName ?? 'Seller';

  static SellerSummary? fromJson(Object? raw) {
    if (raw is! Map || raw['id'] is! String) return null;
    return SellerSummary(
      id: raw['id'] as String,
      companyName: _str(raw['company_name']),
      logoUrl: _str(raw['logo_url']),
      isVerified: raw['is_verified'] == true,
    );
  }
}

/// A product as shown in marketplace lists (GET /products).
class Product {
  final String id;
  final String? sellerId;
  final SellerSummary? seller;
  final String name;
  final String? category;
  final String currency;
  final int moq;
  final String? unit;
  final List<String> imageUrls;
  final List<PriceTier> priceTiers;
  final int variantCount;
  final double? priceMin;
  final double? priceMax;

  const Product({
    required this.id,
    required this.sellerId,
    required this.seller,
    required this.name,
    required this.category,
    required this.currency,
    required this.moq,
    required this.unit,
    required this.imageUrls,
    required this.priceTiers,
    required this.variantCount,
    required this.priceMin,
    required this.priceMax,
  });

  factory Product.fromJson(Map<String, dynamic> j) {
    final variantCount = _toInt(j['variant_count']);
    return Product(
      id: j['id'] as String,
      sellerId: _str(j['seller_id']),
      seller: SellerSummary.fromJson(j['seller']),
      name: _str(j['name']) ?? 'Untitled product',
      category: _str(j['category']),
      currency: _str(j['currency']) ?? 'BDT',
      moq: _toInt(j['moq'], 1).clamp(1, 1 << 31),
      unit: _str(j['unit']),
      imageUrls: (j['image_urls'] as List?)?.whereType<String>().toList() ?? const [],
      priceTiers: PriceTier.listFrom(j['price_tiers']),
      variantCount: variantCount,
      // Tier range; the server falls back to variant prices when there are no tiers.
      priceMin: _toDoubleOrNull(j['price_min']),
      priceMax: _toDoubleOrNull(j['price_max']),
    );
  }

  String? get imageUrl => imageUrls.isEmpty ? null : imageUrls.first;

  /// Same shape as a GET /products item, so [Product.fromJson] reads it back.
  Map<String, dynamic> toJson() => {
        'id': id,
        'seller_id': sellerId,
        'seller': seller == null
            ? null
            : {
                'id': seller!.id,
                'company_name': seller!.companyName,
                'logo_url': seller!.logoUrl,
                'is_verified': seller!.isVerified,
              },
        'name': name,
        'category': category,
        'currency': currency,
        'moq': moq,
        'unit': unit,
        'image_urls': imageUrls,
        'price_tiers': priceTiers.map((t) => t.toJson()).toList(),
        'variant_count': variantCount,
        // Already resolved (variant range for products with variations).
        'price_min': priceMin,
        'price_max': priceMax,
      };

  /// Products not linked to a store can't be ordered.
  bool get canOrder => sellerId != null;

  String get priceLabel => formatPriceRange(currency, priceMin, priceMax);
  String get moqLabel => 'MOQ ${formatQuantity(moq, unit)}';
}

class ProductVariant {
  final String id;
  final Map<String, String> attributes;
  final double price;
  final int? stock;
  final String? imageUrl;
  final bool isDefault;

  const ProductVariant({
    required this.id,
    required this.attributes,
    required this.price,
    this.stock,
    this.imageUrl,
    this.isDefault = false,
  });

  factory ProductVariant.fromJson(Map<String, dynamic> j) {
    final attrs = <String, String>{};
    final raw = j['attributes'];
    if (raw is Map) {
      raw.forEach((k, v) {
        if (v != null && '$v'.trim().isNotEmpty) attrs['$k'] = '$v'.trim();
      });
    }
    return ProductVariant(
      id: j['id'] as String,
      attributes: attrs,
      price: _toDouble(j['price']),
      stock: _toIntOrNull(j['stock']),
      imageUrl: _str(j['image_url']),
      isDefault: j['is_default'] == true,
    );
  }

  /// "Black / XL", in the product's variation order — matches the server's label.
  String label(List<String> types) {
    final keys = types.isNotEmpty ? types : attributes.keys.toList();
    return keys.map((k) => attributes[k]).whereType<String>().join(' / ');
  }
}

/// Full product (GET /products/{id}).
class ProductDetail {
  final Product summary;
  final String? description;
  final String status;
  final int? stock;
  final List<String> variationTypes;
  final List<ProductVariant> variants;
  final bool sampleAvailable;
  final double? samplePrice;

  const ProductDetail({
    required this.summary,
    required this.description,
    required this.status,
    required this.stock,
    required this.variationTypes,
    required this.variants,
    required this.sampleAvailable,
    required this.samplePrice,
  });

  factory ProductDetail.fromJson(Map<String, dynamic> j) {
    final variants = (j['variants'] as List?)
            ?.whereType<Map>()
            .map((m) => ProductVariant.fromJson(Map<String, dynamic>.from(m)))
            .toList() ??
        const <ProductVariant>[];
    final tiers = PriceTier.listFrom(j['price_tiers']);
    // The quantity decides the price (tiers); variant prices only count
    // when there are no tiers.
    final prices = tiers.isNotEmpty ? tiers.map((t) => t.price).toList() : variants.map((v) => v.price).toList();
    prices.sort();

    var types = (j['variation_types'] as List?)?.whereType<String>().toList() ?? <String>[];
    if (types.isEmpty && variants.isNotEmpty) types = variants.first.attributes.keys.toList();

    final summary = Product(
      id: j['id'] as String,
      sellerId: _str(j['seller_id']),
      seller: SellerSummary.fromJson(j['seller']),
      name: _str(j['name']) ?? 'Untitled product',
      category: _str(j['category']),
      currency: _str(j['currency']) ?? 'BDT',
      moq: _toInt(j['moq'], 1).clamp(1, 1 << 31),
      unit: _str(j['unit']),
      imageUrls: (j['image_urls'] as List?)?.whereType<String>().toList() ?? const [],
      priceTiers: tiers,
      variantCount: variants.length,
      priceMin: prices.isEmpty ? null : prices.first,
      priceMax: prices.isEmpty ? null : prices.last,
    );
    return ProductDetail(
      summary: summary,
      description: _str(j['description']),
      status: _str(j['status']) ?? 'active',
      stock: _toIntOrNull(j['stock']),
      variationTypes: types,
      variants: variants,
      sampleAvailable: j['sample_enabled'] == true || j['sample_available'] == true,
      samplePrice: _toDoubleOrNull(j['sample_price']),
    );
  }

  String get id => summary.id;
  bool get hasVariants => variants.isNotEmpty;
  bool get isActive => status == 'active';
  bool get canOrder => summary.canOrder && isActive && (summary.priceTiers.isNotEmpty || hasVariants);

  /// Price depends on quantity (tiers), the same for every variation.
  bool get hasTiers => summary.priceTiers.isNotEmpty;

  /// Unit price the server will charge: the tier the quantity reaches, or,
  /// for products without tiers, the chosen variation's price.
  double? unitPrice({ProductVariant? variant, required int quantity}) =>
      PriceTier.priceFor(summary.priceTiers, quantity) ?? variant?.price;

  /// All images: product photos first, then distinct variant photos.
  List<String> get allImages {
    final urls = <String>[...summary.imageUrls];
    for (final v in variants) {
      if (v.imageUrl != null && !urls.contains(v.imageUrl)) urls.add(v.imageUrl!);
    }
    return urls;
  }

  /// Distinct values of one variation type, in first-seen order.
  List<String> optionsFor(String type) {
    final seen = <String>[];
    for (final v in variants) {
      final value = v.attributes[type];
      if (value != null && !seen.contains(value)) seen.add(value);
    }
    return seen;
  }

  /// The variation the photos belong to (usually Color), or null. A type
  /// qualifies when each of its options has exactly one photo and the photos
  /// differ between options — so for "Color + Size" only Color shows photos.
  String? get imageVariationType {
    for (final type in variationTypes) {
      final options = optionsFor(type);
      final images = <String>{};
      var ok = options.isNotEmpty;
      for (final value in options) {
        final urls = variants.where((v) => v.attributes[type] == value).map((v) => v.imageUrl).toSet();
        if (urls.length != 1 || urls.first == null) {
          ok = false;
          break;
        }
        images.add(urls.first!);
      }
      if (ok && (options.length == 1 || images.length > 1)) return type;
    }
    return null;
  }

  /// The photo for one option of [imageVariationType]; null for other types.
  String? optionImage(String type, String value) {
    if (type != imageVariationType) return null;
    return variants.where((v) => v.attributes[type] == value && v.imageUrl != null).firstOrNull?.imageUrl;
  }

  ProductVariant? variantMatching(Map<String, String> selection) {
    for (final v in variants) {
      if (variationTypes.every((t) => v.attributes[t] == selection[t])) return v;
    }
    return null;
  }

  ProductVariant? get defaultVariant {
    if (variants.isEmpty) return null;
    return variants.firstWhere((v) => v.isDefault, orElse: () => variants.first);
  }
}

class Category {
  final String name;
  final int count;

  /// Photo of the category's newest product, if any.
  final String? imageUrl;
  const Category(this.name, this.count, {this.imageUrl});

  factory Category.fromJson(Map<String, dynamic> j) =>
      Category(_str(j['name']) ?? '', _toInt(j['count']), imageUrl: _str(j['image_url']));
}
