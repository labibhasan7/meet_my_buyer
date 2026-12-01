import 'package:flutter_test/flutter_test.dart';
import 'package:meet_my_app_buyer/core/format.dart';
import 'package:meet_my_app_buyer/models/cart_item_model.dart';
import 'package:meet_my_app_buyer/models/product.dart';

void main() {
  group('PriceTier.priceFor matches the server rule', () {
    const tiers = [
      PriceTier(minQty: 21, maxQty: 30, price: 40),
      PriceTier(minQty: 1, maxQty: 10, price: 50),
      PriceTier(minQty: 11, maxQty: 20, price: 45),
    ];

    test('highest min_qty reached', () {
      expect(PriceTier.priceFor(tiers, 1), 50);
      expect(PriceTier.priceFor(tiers, 11), 45);
      expect(PriceTier.priceFor(tiers, 20), 45);
      expect(PriceTier.priceFor(tiers, 500), 40);
    });

    test('below every tier uses the lowest tier', () {
      expect(PriceTier.priceFor(const [PriceTier(minQty: 10, price: 9)], 3), 9);
    });

    test('no tiers', () => expect(PriceTier.priceFor(const [], 5), isNull));
  });

  test('list item shows the server price range (tiers)', () {
    final p = Product.fromJson({
      'id': 'p1',
      'seller_id': 's1',
      'seller': {'id': 's1', 'company_name': 'Acme', 'is_verified': true, 'logo_url': null},
      'name': 'abc',
      'currency': 'BDT',
      'moq': 1,
      'unit': 'Pieces [pcs]',
      'image_urls': ['https://x/1.png'],
      'price_tiers': [
        {'min_qty': 1, 'max_qty': 10, 'price': 50.0},
      ],
      'price_min': 40.0,
      'price_max': 50.0,
      'variant_count': 2,
    });
    expect(p.priceMin, 40);
    expect(p.priceMax, 50);
    expect(p.priceLabel, '৳40 - 50');
    expect(p.moqLabel, 'MOQ 1 pcs');
    expect(p.seller!.displayName, 'Acme');
    expect(p.canOrder, isTrue);
  });

  test('product without a store cannot be ordered', () {
    final p = Product.fromJson({'id': 'p', 'seller_id': null, 'name': 'x', 'moq': 2, 'variant_count': 0});
    expect(p.canOrder, isFalse);
    expect(p.priceLabel, 'Price on request');
  });

  group('ProductDetail', () {
    final detail = ProductDetail.fromJson({
      'id': 'p1',
      'seller_id': 's1',
      'name': 'Shirt',
      'status': 'active',
      'currency': 'BDT',
      'moq': 10,
      'variation_types': ['Color', 'Size'],
      'price_tiers': [
        {'min_qty': 1, 'price': 99},
      ],
      'variants': [
        {'id': 'v1', 'attributes': {'Color': 'Red', 'Size': 'M'}, 'price': 450, 'stock': 5, 'is_default': false},
        {'id': 'v2', 'attributes': {'Color': 'Blue', 'Size': 'L'}, 'price': 470, 'is_default': true},
      ],
    });

    test('quantity tiers decide the price for every variation', () {
      final v = detail.variantMatching({'Color': 'Red', 'Size': 'M'});
      expect(v!.id, 'v1');
      expect(detail.unitPrice(variant: v, quantity: 1000), 99);
      expect(detail.unitPrice(variant: detail.variants[1], quantity: 10), 99);
      expect(v.label(detail.variationTypes), 'Red / M');
    });

    test('without tiers the variation price is used', () {
      final noTiers = ProductDetail.fromJson({
        'id': 'p2', 'seller_id': 's1', 'name': 'Cap', 'status': 'active', 'moq': 1,
        'variation_types': ['Color'],
        'variants': [
          {'id': 'a', 'attributes': {'Color': 'Red'}, 'price': 30},
          {'id': 'b', 'attributes': {'Color': 'Blue'}, 'price': 35},
        ],
      });
      expect(noTiers.unitPrice(variant: noTiers.variants[1], quantity: 5), 35);
      expect(noTiers.unitPrice(variant: null, quantity: 5), isNull);
      expect(noTiers.summary.priceLabel, '৳30 - 35');
    });

    test('default variant and options', () {
      expect(detail.defaultVariant!.id, 'v2');
      expect(detail.optionsFor('Color'), ['Red', 'Blue']);
      expect(detail.variantMatching({'Color': 'Red', 'Size': 'L'}), isNull);
      expect(detail.summary.priceLabel, '৳99');
    });
  });

  test('cart item survives a save/load round trip and sends only API fields', () {
    final item = CartItem(
      productId: 'p1',
      variantId: null,
      name: 'Tape',
      variantLabel: null,
      imageUrl: null,
      unit: 'Rolls',
      currency: 'BDT',
      moq: 50,
      priceTiers: const [PriceTier(minQty: 1, price: 10), PriceTier(minQty: 100, price: 8)],
      variantPrice: null,
      quantity: 120,
    );
    final copy = CartItem.fromJson(item.toJson());
    expect(CartPricing([copy]).subtotal(copy), 960);
    final withVariant = CartItem.fromJson({...item.toJson(), 'variant_id': 'v1', 'variant_price': 3.0});
    expect(CartPricing([withVariant]).unitPrice(withVariant), 8); // tiers decide, not the variant price
    expect(copy.toOrderItem(), {'product_id': 'p1', 'quantity': 120});
    copy.quantity = 20;
    expect(CartPricing([copy]).meetsMoq(copy), isFalse);
  });

  test('formatting', () {
    expect(formatMoney('BDT', 150000), '৳150,000');
    expect(shortUnit('Pieces [pcs]'), 'pcs');
    expect(shortUnit(null), 'units');
    expect(formatQuantity(1200, 'Rolls'), '1,200 Rolls');
  });

  test('saved wishlist product reloads with the same price and store', () {
    final p = Product.fromJson({
      'id': 'p1',
      'seller_id': 's1',
      'seller': {'id': 's1', 'company_name': 'Acme', 'is_verified': true},
      'name': 'Shirt',
      'moq': 10,
      'unit': 'Pieces [pcs]',
      'price_tiers': [
        {'min_qty': 1, 'price': 99},
      ],
      'price_min': 99,
      'price_max': 120,
      'variant_count': 3,
    });
    final back = Product.fromJson(p.toJson());
    expect(back.priceLabel, p.priceLabel);
    expect(back.priceLabel, '৳99 - 120');
    expect(back.seller!.displayName, 'Acme');
    expect(back.moqLabel, 'MOQ 10 pcs');
  });

  test('tier range labels', () {
    const tiers = [
      PriceTier(minQty: 1, maxQty: 10, price: 50),
      PriceTier(minQty: 11, price: 45),
      PriceTier(minQty: 21, price: 40),
    ];
    expect(tierRangeLabel(tiers, 0, 'Pieces [pcs]'), '1–10 pcs');
    expect(tierRangeLabel(tiers, 1, 'Pieces [pcs]'), '11–20 pcs');
    expect(tierRangeLabel(tiers, 2, 'Pieces [pcs]'), '21+ pcs');
    // The last tier is open-ended even if a maximum was saved.
    const capped = [PriceTier(minQty: 10, maxQty: 50, price: 80), PriceTier(minQty: 51, maxQty: 60, price: 75)];
    expect(tierRangeLabel(capped, 1, 'Pieces [pcs]'), '51+ pcs');
  });

  test('photos show only on the variation they belong to', () {
    Map<String, dynamic> v(String id, String color, String rom, String? img) =>
        {'id': id, 'attributes': {'Color': color, 'Rom': rom}, 'price': 1, 'image_url': img};
    final phone = ProductDetail.fromJson({
      'id': 'p', 'seller_id': 's', 'name': 'Phone', 'status': 'active', 'moq': 1,
      'variation_types': ['Color', 'Rom'],
      'variants': [
        v('1', 'White', '256', 'w.png'), v('2', 'White', '512', 'w.png'),
        v('3', 'Blue', '256', 'b.png'), v('4', 'Blue', '512', 'b.png'),
      ],
    });
    expect(phone.imageVariationType, 'Color');
    expect(phone.optionImage('Color', 'Blue'), 'b.png');
    expect(phone.optionImage('Rom', '256'), isNull);

    final noPhotos = ProductDetail.fromJson({
      'id': 'q', 'seller_id': 's', 'name': 'Shirt', 'status': 'active', 'moq': 1,
      'variation_types': ['Color', 'Rom'],
      'variants': [v('1', 'Red', 'S', null), v('2', 'Blue', 'S', null)],
    });
    expect(noPhotos.imageVariationType, isNull);
  });

  test('other currencies keep a space', () {
    expect(formatMoney('USD', 10), 'USD 10');
    expect(formatPriceRange('BDT', 40, 50), '৳40 - 50');
  });
}
