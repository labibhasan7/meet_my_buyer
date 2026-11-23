import 'package:flutter_test/flutter_test.dart';
import 'package:meet_my_app_buyer/core/format.dart';
import 'package:meet_my_app_buyer/models/post.dart';

void main() {
  test('post from the For you feed', () {
    final p = Post.fromJson({
      'id': 'post1',
      'seller_id': 's1',
      'body': 'New stock',
      'image_urls': ['https://x/a.png'],
      'created_at': '2026-11-23T10:00:00+00:00',
      'seller': {'id': 's1', 'company_name': 'Acme', 'logo_url': null, 'is_verified': true, 'business_type': 'Manufacturer'},
      'products': [
        {'id': 'p1', 'seller_id': 's1', 'name': 'Tape', 'currency': 'BDT', 'moq': 10, 'unit': 'Rolls',
         'status': 'active', 'image_urls': [], 'price_min': 8.0, 'price_max': 10.0},
      ],
      'interested_count': 3,
      'comment_count': 1,
      'is_interested': true,
      'is_mine': false,
      'from_known_seller': true,
    });
    expect(p.sellerName, 'Acme');
    expect(p.sellerBusinessType, 'Manufacturer');
    expect(p.products.single.priceLabel, 'Tk 8 - 10');
    expect(p.fromKnownSeller, isTrue);
    final toggled = p.copyWith(isInterested: false, interestedCount: 2);
    expect(toggled.isInterested, isFalse);
    expect(toggled.commentCount, 1);
  });

  test('comment author', () {
    final c = PostComment.fromJson({
      'id': 'c1',
      'body': 'Price for 500?',
      'author': {'id': 'u1', 'name': 'Rahim', 'logo_url': null, 'is_seller': false},
      'is_mine': true,
      'can_delete': true,
    });
    expect(c.authorName, 'Rahim');
    expect(c.authorId, 'u1');
    expect(c.authorIsSeller, isFalse);
  });

  test('timeAgo', () {
    final now = DateTime(2026, 11, 23, 12);
    expect(timeAgo(now.subtract(const Duration(seconds: 20)), now: now), 'just now');
    expect(timeAgo(now.subtract(const Duration(minutes: 5)), now: now), '5m');
    expect(timeAgo(now.subtract(const Duration(hours: 3)), now: now), '3h');
    expect(timeAgo(now.subtract(const Duration(days: 2)), now: now), '2d');
    expect(timeAgo(DateTime(2026, 11, 1), now: now), '1 Nov');
    expect(timeAgo(DateTime(2025, 11, 1), now: now), '1 Nov 2025');
  });
}
