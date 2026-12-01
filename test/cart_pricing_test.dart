import 'package:flutter_test/flutter_test.dart';
import 'package:meet_my_app_buyer/models/cart_item_model.dart';
import 'package:meet_my_app_buyer/models/product.dart';

CartItem _line(String variant, int qty, {String product = 'p1', bool selected = true}) => CartItem(
      productId: product,
      variantId: variant,
      name: 'Shirt',
      variantLabel: variant,
      imageUrl: null,
      unit: 'Pieces [pcs]',
      currency: 'BDT',
      moq: 100,
      priceTiers: PriceTier.listFrom([
        {'min_qty': 1, 'max_qty': 99, 'price': 500},
        {'min_qty': 100, 'max_qty': null, 'price': 450},
      ]),
      variantPrice: null,
      quantity: qty,
      isSelected: selected,
    );

void main() {
  test('variations count together for the minimum order and price tier', () {
    final red = _line('red', 60), blue = _line('blue', 40);
    final pricing = CartPricing([red, blue]);
    expect(pricing.productQuantity(red), 100);
    expect(pricing.meetsMoq(red), isTrue);
    expect(pricing.unitPrice(blue), 450);
    expect(pricing.total([red, blue]), 45000);
    expect(pricing.productsBelowMoq([red, blue]), 0);
  });

  test('below the minimum when the combined quantity is short', () {
    final red = _line('red', 60), blue = _line('blue', 30);
    final pricing = CartPricing([red, blue]);
    expect(pricing.meetsMoq(blue), isFalse);
    expect(pricing.unitPrice(red), 500);
    expect(pricing.productsBelowMoq([red, blue]), 1);
  });

  test('other products are counted separately', () {
    final a = _line('red', 100), b = _line('x', 10, product: 'p2');
    final pricing = CartPricing([a, b]);
    expect(pricing.meetsMoq(a), isTrue);
    expect(pricing.meetsMoq(b), isFalse);
  });
}
