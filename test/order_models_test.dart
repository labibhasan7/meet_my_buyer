import 'package:flutter_test/flutter_test.dart';
import 'package:meet_my_app_buyer/models/buyer_details.dart';
import 'package:meet_my_app_buyer/models/buyer_order.dart';
import 'package:meet_my_app_buyer/providers/order_provider.dart';

void main() {
  test('order response: money strings, status, seller and items', () {
    final o = BuyerOrder.fromJson({
      'id': 'o1',
      'order_number': 'MMP-000012',
      'status': 'new',
      'currency': 'BDT',
      'subtotal': '960.00',
      'delivery_charge': '0.00',
      'discount': '0.00',
      'total': '960.00',
      'created_at': '2026-11-23T10:00:00+00:00',
      'seller': {'id': 's1', 'company_name': 'Acme', 'phone': '017', 'is_verified': true},
      'items': [
        {
          'product_id': 'p1',
          'product_name': 'Tape',
          'variant_label': null,
          'unit': 'Rolls',
          'quantity': 120,
          'unit_price': '8.00',
          'line_total': '960.00',
        },
      ],
    });
    expect(o.orderNumber, 'MMP-000012');
    expect(o.status, OrderStatus.newOrder);
    expect(o.canCancel, isTrue);
    expect(o.total, 960);
    expect(o.seller!.displayName, 'Acme');
    expect(o.items.single.unitPrice, 8);
    expect(OrderStatus.parse('accepted').label, 'Accepted');
  });

  test('buyer details: request bodies and metadata round trip', () {
    const d = BuyerDetails(name: ' Rahim ', phone: '017', company: '', address: 'Dhaka');
    expect(d.isComplete, isTrue);
    expect(d.toOrderJson(), {'name': 'Rahim', 'phone': '017', 'company': null, 'address': 'Dhaka'});
    expect(d.toCheckoutJson(), {'name': 'Rahim', 'phone': '017', 'company': null});
    final back = BuyerDetails.fromMetadata({BuyerDetails.metadataKey: d.toJson()});
    expect(back.name, 'Rahim');
    expect(BuyerDetails.fromMetadata(null), BuyerDetails.empty);
  });

  test('order filters group statuses', () {
    BuyerOrder withStatus(String s) => BuyerOrder.fromJson({'id': s, 'status': s, 'total': '0'});
    final rejected = withStatus('rejected');
    final cancelled = withStatus('cancelled');
    expect(OrderFilter.closed.matches(rejected), isTrue);
    expect(OrderFilter.closed.matches(cancelled), isTrue);
    expect(OrderFilter.newOrders.matches(withStatus('new')), isTrue);
    expect(OrderFilter.newOrders.matches(rejected), isFalse);
    expect(cancelled.canCancel, isFalse);
  });
}
