/// A category the buyer is interested in: picked by them, or learned from
/// their searches.
class Interest {
  final String category;
  final bool picked;
  final int score;
  const Interest({required this.category, required this.picked, required this.score});

  factory Interest.fromJson(Map<String, dynamic> j) => Interest(
        category: j['category'] as String? ?? '',
        picked: j['source'] == 'picked',
        score: (j['score'] as num?)?.toInt() ?? 1,
      );
}

/// GET /buyer/profile: the buyer's district and interests.
class BuyerProfile {
  final String? district;
  final String? division;
  final bool onboarded;
  final List<Interest> interests;

  const BuyerProfile({this.district, this.division, this.onboarded = false, this.interests = const []});

  bool get hasTaste => district != null || interests.isNotEmpty;

  factory BuyerProfile.fromJson(Map<String, dynamic> j) => BuyerProfile(
        district: j['district'] as String?,
        division: j['division'] as String?,
        onboarded: j['onboarded'] == true,
        interests: (j['interests'] as List? ?? const [])
            .whereType<Map>()
            .map((m) => Interest.fromJson(Map<String, dynamic>.from(m)))
            .where((i) => i.category.isNotEmpty)
            .toList(),
      );
}
