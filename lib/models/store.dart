/// A seller's public store profile (GET /sellers/{id}).
class Store {
  final String id;
  final String? companyName;
  final String? contactName;
  final String? phone;
  final String? businessType;
  final String? address;
  final String? logoUrl;
  final String? coverUrl;
  final String? about;
  final int? yearEstablished;
  final List<String> mainCategories;
  final bool isVerified;
  final DateTime? createdAt;

  /// Active products; only in store lists (GET /sellers?type=...).
  final int? productCount;

  const Store({
    required this.id,
    this.companyName,
    this.contactName,
    this.phone,
    this.businessType,
    this.address,
    this.logoUrl,
    this.coverUrl,
    this.about,
    this.yearEstablished,
    this.mainCategories = const [],
    this.isVerified = false,
    this.createdAt,
    this.productCount,
  });

  String get displayName => companyName ?? 'Seller';

  factory Store.fromJson(Map<String, dynamic> j) {
    String? s(String key) {
      final v = j[key];
      if (v is! String) return null;
      final t = v.trim();
      return t.isEmpty ? null : t;
    }

    final year = j['year_established'];
    return Store(
      id: j['id'] as String,
      companyName: s('company_name'),
      contactName: s('contact_name'),
      phone: s('phone'),
      businessType: s('business_type'),
      address: s('address'),
      logoUrl: s('logo_url'),
      coverUrl: s('cover_url'),
      about: s('about'),
      yearEstablished: year is num ? year.toInt() : int.tryParse('${year ?? ''}'),
      mainCategories: (j['main_categories'] as List?)
              ?.whereType<String>()
              .map((c) => c.trim())
              .where((c) => c.isNotEmpty)
              .toList() ??
          const [],
      isVerified: j['is_verified'] == true,
      createdAt: DateTime.tryParse('${j['created_at'] ?? ''}'),
      productCount: (j['product_count'] as num?)?.toInt(),
    );
  }
}

/// Which stores a Home tab lists.
enum StoreKind {
  manufacturer('manufacturer', 'Manufacturers'),
  wholesaler('wholesaler', 'Wholesalers');

  const StoreKind(this.apiValue, this.label);
  final String apiValue;
  final String label;
}

/// A Home promo slider banner (GET /banners).
class PromoBanner {
  final String id;
  final String imageUrl;
  final String? title;

  /// 'product' or 'store', with [linkId]; null when the banner isn't tappable.
  final String? linkType;
  final String? linkId;

  const PromoBanner({required this.id, required this.imageUrl, this.title, this.linkType, this.linkId});

  static PromoBanner? fromJson(Map<String, dynamic> j) {
    final image = j['image_url'];
    if (j['id'] is! String || image is! String || image.trim().isEmpty) return null;
    final type = j['link_type'];
    final link = j['link_id'];
    final valid = (type == 'product' || type == 'store') && link is String;
    return PromoBanner(
      id: j['id'] as String,
      imageUrl: image.trim(),
      title: (j['title'] as String?)?.trim(),
      linkType: valid ? type as String : null,
      linkId: valid ? link : null,
    );
  }
}
