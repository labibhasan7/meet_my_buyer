import 'package:meet_my_app_buyer/core/api/api_client.dart';
import 'package:meet_my_app_buyer/models/post.dart';

/// Discover posts, interest and comments. All need login.
///
/// Read-only for buyers: never call POST/PUT/DELETE /posts (create, edit,
/// delete) — those create a seller account for the caller.
class PostService {
  PostService({ApiClient? client}) : _client = client ?? ApiClient();

  static const int pageSize = 20;

  final ApiClient _client;

  /// The For you feed, or one store's posts (newest first) with [sellerId].
  Future<List<Post>> listPosts({int limit = pageSize, int offset = 0, String? sellerId}) async {
    final body = await _client.get('/posts', query: {
      'limit': '$limit',
      'offset': '$offset',
      if (sellerId != null) 'seller_id': sellerId else 'feed': 'for_you',
    });
    return (body as List).whereType<Map>().map((m) => Post.fromJson(Map<String, dynamic>.from(m))).toList();
  }

  /// Marks or unmarks Interested. Returns (interestedCount, isInterested).
  Future<(int, bool)> setInterested(String postId, bool interested) async {
    final path = '/posts/$postId/interest';
    final body = Map<String, dynamic>.from((interested ? await _client.put(path) : await _client.delete(path)) as Map);
    return ((body['interested_count'] as num?)?.toInt() ?? 0, body['is_interested'] == true);
  }

  Future<List<PostComment>> listComments(String postId, {int limit = 100, int offset = 0}) async {
    final body = await _client.get('/posts/$postId/comments', query: {'limit': '$limit', 'offset': '$offset'});
    return (body as List)
        .whereType<Map>()
        .map((m) => PostComment.fromJson(Map<String, dynamic>.from(m)))
        .toList();
  }

  Future<PostComment> addComment(String postId, String text) async {
    final body = await _client.post('/posts/$postId/comments', {'body': text.trim()});
    return PostComment.fromJson(Map<String, dynamic>.from(body as Map));
  }

  Future<void> deleteComment(String postId, String commentId) =>
      _client.delete('/posts/$postId/comments/$commentId');
}
