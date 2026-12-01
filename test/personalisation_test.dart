import 'package:flutter_test/flutter_test.dart';
import 'package:meet_my_app_buyer/core/bd_districts.dart';
import 'package:meet_my_app_buyer/models/buyer_profile.dart';
import 'package:meet_my_app_buyer/models/product.dart';

void main() {
  test('64 districts in 8 divisions, names unique', () {
    expect(bdDistricts.length, 64);
    expect(bdDistricts.map((d) => d.name).toSet().length, 64);
    expect(districtsByDivision().length, 8);
  });

  test('nearest district from a location', () {
    expect(nearestDistrict(23.78, 90.40)?.name, 'Dhaka'); // central Dhaka
    expect(nearestDistrict(22.34, 91.81)?.name, 'Chattogram');
    expect(nearestDistrict(24.90, 91.87)?.name, 'Sylhet');
    expect(nearestDistrict(24.37, 88.60)?.name, 'Rajshahi');
    expect(nearestDistrict(51.5, -0.12), isNull); // London: outside Bangladesh
  });

  test('buyer profile from GET /buyer/profile', () {
    final p = BuyerProfile.fromJson({
      'district': 'Gazipur',
      'division': 'Dhaka',
      'onboarded': true,
      'interests': [
        {'category': 'Mobile Phones', 'source': 'picked', 'score': 1},
        {'category': 'Clothing', 'source': 'search', 'score': 3},
        {'category': '', 'source': 'search', 'score': 1},
      ],
    });
    expect(p.onboarded, isTrue);
    expect(p.hasTaste, isTrue);
    expect(p.interests.map((i) => i.category), ['Mobile Phones', 'Clothing']);
    expect(p.interests.first.picked, isTrue);
    expect(p.interests.last.picked, isFalse);
    expect(const BuyerProfile().hasTaste, isFalse);
  });

  test('category carries its photo', () {
    final c = Category.fromJson({'name': 'Mobile Phones', 'count': 4, 'image_url': 'https://x/p.png'});
    expect(c.imageUrl, 'https://x/p.png');
    expect(Category.fromJson({'name': 'Fashion', 'count': 1, 'image_url': null}).imageUrl, isNull);
  });
}
