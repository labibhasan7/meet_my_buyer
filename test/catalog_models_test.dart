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

  test('list item with variants shows the variant price range, not tiers', () {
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
      'variant_price_min': 10.0,
      'variant_price_max': 12.5,
    });
    expect(p.priceMin, 10);
    expect(p.priceMax, 12.5);
    expect(p.priceLabel, 'Tk 10.00 - 12.50');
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

    test('variant price is flat and ignores tiers', () {
      final v = detail.variantMatching({'Color': 'Red', 'Size': 'M'});
      expect(v!.id, 'v1');
      expect(detail.unitPrice(variant: v, quantity: 1000), 450);
      expect(detail.unitPrice(variant: null, quantity: 10), isNull);
      expect(v.label(detail.variationTypes), 'Red / M');
    });

    test('default variant and options', () {
      expect(detail.defaultVariant!.id, 'v2');
      expect(detail.optionsFor('Color'), ['Red', 'Blue']);
      expect(detail.variantMatching({'Color': 'Red', 'Size': 'L'}), isNull);
      expect(detail.summary.priceLabel, 'Tk 450 - 470');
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
    expect(copy.subtotal, 960);
    expect(copy.toOrderItem(), {'product_id': 'p1', 'quantity': 120});
    copy.quantity = 20;
    expect(copy.meetsMoq, isFalse);
  });

  test('formatting', () {
    expect(formatMoney('BDT', 150000), 'Tk 150,000');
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
      'price_max': 99,
      'variant_count': 3,
      'variant_price_min': 450,
      'variant_price_max': 470,
    });
    final back = Product.fromJson(p.toJson());
    expect(back.priceLabel, p.priceLabel);
    expect(back.priceLabel, 'Tk 450 - 470');
    expect(back.seller!.displayName, 'Acme');
    expect(back.moqLabel, 'MOQ 10 pcs');
  });
}
