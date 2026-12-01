import 'package:flutter_test/flutter_test.dart';
import 'package:meet_my_app_buyer/models/store.dart';

void main() {
  test('store card from GET /sellers?type=', () {
    final s = Store.fromJson({
      'id': 's1',
      'company_name': ' Acme Textiles ',
      'business_type': 'Manufacturer',
      'address': 'Gazipur',
      'main_categories': ['Fashion', ' ', 'Fabric'],
      'year_established': 2015,
      'is_verified': true,
      'product_count': 12,
    });
    expect(s.displayName, 'Acme Textiles');
    expect(s.mainCategories, ['Fashion', 'Fabric']);
    expect(s.productCount, 12);
    expect(s.phone, isNull);
    expect(StoreKind.wholesaler.apiValue, 'wholesaler');
  });

  group('PromoBanner', () {
    test('tappable product banner', () {
      final b = PromoBanner.fromJson(
          {'id': 'b1', 'image_url': 'https://x/b.jpg', 'title': 'Eid sale', 'link_type': 'product', 'link_id': 'p1'})!;
      expect(b.linkType, 'product');
      expect(b.linkId, 'p1');
    });

    test('unknown link type is ignored, missing image is skipped', () {
      final b = PromoBanner.fromJson({'id': 'b2', 'image_url': 'https://x/c.jpg', 'link_type': 'url', 'link_id': 'z'})!;
      expect(b.linkType, isNull);
      expect(b.linkId, isNull);
      expect(PromoBanner.fromJson({'id': 'b3', 'image_url': ' '}), isNull);
    });
  });
}
