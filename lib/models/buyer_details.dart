/// The buyer's contact and delivery details, used to prefill checkout.
///
/// Stored in the Supabase Auth user metadata under [metadataKey] (not in a
/// table), so they follow the buyer across devices. Namespaced so they never
/// collide with seller signup fields if the same email also has a store.
class BuyerDetails {
  static const String metadataKey = 'buyer_details';

  final String name;
  final String phone;
  final String company;
  final String address;

  const BuyerDetails({
    this.name = '',
    this.phone = '',
    this.company = '',
    this.address = '',
  });

  static const BuyerDetails empty = BuyerDetails();

  /// All fields the backend requires to place an order are filled in.
  bool get isComplete =>
      name.trim().isNotEmpty && phone.trim().isNotEmpty && address.trim().isNotEmpty;

  factory BuyerDetails.fromMetadata(Map<String, dynamic>? metadata) {
    final raw = metadata?[metadataKey];
    if (raw is! Map) return empty;
    String read(String key) => (raw[key] is String) ? (raw[key] as String) : '';
    return BuyerDetails(
      name: read('name'),
      phone: read('phone'),
      company: read('company'),
      address: read('address'),
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name.trim(),
        'phone': phone.trim(),
        'company': company.trim(),
        'address': address.trim(),
      };

  /// Body for the `buyer` field of POST /buyer/orders.
  Map<String, dynamic> toOrderJson() => {
        'name': name.trim(),
        'phone': phone.trim(),
        'company': company.trim().isEmpty ? null : company.trim(),
        'address': address.trim(),
      };

  /// Body for the `buyer` field of POST /buyer/checkouts (no address there).
  Map<String, dynamic> toCheckoutJson() => {
        'name': name.trim().isEmpty ? null : name.trim(),
        'phone': phone.trim().isEmpty ? null : phone.trim(),
        'company': company.trim().isEmpty ? null : company.trim(),
      };

  @override
  bool operator ==(Object other) =>
      other is BuyerDetails &&
      other.name == name &&
      other.phone == phone &&
      other.company == company &&
      other.address == address;

  @override
  int get hashCode => Object.hash(name, phone, company, address);
}
