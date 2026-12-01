import 'package:meet_my_app_buyer/core/api/api_client.dart';
import 'package:meet_my_app_buyer/models/buyer_profile.dart';

/// The buyer's district, interests and search history (/buyer/...). Login required.
class BuyerProfileService {
  BuyerProfileService({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  BuyerProfile _parse(dynamic body) => BuyerProfile.fromJson(Map<String, dynamic>.from(body as Map));

  Future<BuyerProfile> get() async => _parse(await _client.get('/buyer/profile'));

  /// [district]: a district name, or '' to clear it.
  Future<BuyerProfile> update({String? district, bool? onboarded}) async => _parse(await _client.patch(
        '/buyer/profile',
        {'district': ?district, 'onboarded': ?onboarded},
      ));

  /// Sets the picked interests (learned ones stay).
  Future<BuyerProfile> setPickedInterests(List<String> categories) async =>
      _parse(await _client.put('/buyer/interests', {'categories': categories}));

  Future<BuyerProfile> removeInterest(String category) async =>
      _parse(await _client.delete('/buyer/interests/${Uri.encodeComponent(category)}'));

  /// Saves a search; matching categories join the interests.
  Future<void> recordSearch(String query) => _client.post('/buyer/searches', {'query': query});

  /// Deletes search history and the interests learned from it.
  Future<void> clearSearchHistory() => _client.delete('/buyer/searches');
}
