import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:meet_my_app_buyer/core/api/api_client.dart';
import 'package:meet_my_app_buyer/models/rfq.dart';

/// The buyer's RFQs (/buyer/rfqs). Sellers of the chosen category see them
/// and reply by chat.
class RfqService {
  RfqService({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  Future<List<Rfq>> mine() async {
    final body = await _client.get('/buyer/rfqs');
    return (body as List).whereType<Map>().map((m) => Rfq.fromJson(Map<String, dynamic>.from(m))).toList();
  }

  Future<Rfq> create({
    required String category,
    required String productName,
    required String? imageUrl,
    required int quantity,
    required double targetPrice,
    String? buyerName,
  }) async {
    final res = await _client.post('/buyer/rfqs', {
      'category': category,
      'product_name': productName,
      'image_url': ?imageUrl,
      'quantity': quantity,
      'target_price': targetPrice,
      if (buyerName != null && buyerName.trim().isNotEmpty) 'buyer_name': buyerName.trim(),
    });
    return Rfq.fromJson(Map<String, dynamic>.from(res as Map));
  }

  Future<Rfq> close(String id) async =>
      Rfq.fromJson(Map<String, dynamic>.from(await _client.post('/buyer/rfqs/$id/close') as Map));

  Future<void> delete(String id) => _client.delete('/buyer/rfqs/$id');

  /// Uploads the product photo; returns its URL for [create].
  Future<String> uploadPhoto(XFile photo) async {
    final bytes = await photo.readAsBytes();
    final name = photo.name.isNotEmpty ? photo.name : 'photo.jpg';
    final res = await _client.postFile(
      '/uploads/rfq-image',
      http.MultipartFile.fromBytes('file', bytes, filename: name),
    );
    return (res as Map)['url'] as String;
  }
}
