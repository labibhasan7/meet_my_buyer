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
    );
  }
}
