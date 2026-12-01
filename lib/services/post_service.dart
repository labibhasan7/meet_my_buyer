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

  Future<Post> getPost(String postId) async =>
      Post.fromJson(Map<String, dynamic>.from(await _client.get('/posts/$postId') as Map));

  /// Marks or unmarks Interested. Returns (interestedCount, isInterested).
  Future<(int, bool)> setInterested(String postId, bool interested) async {
    final path = '/posts/$postId/interest';
    final body = Map<String, dynamic>.from((interested ? await _client.put(path) : await _client.delete(path)) as Map);
    return ((body['interested_count'] as num?)?.toInt() ?? 0, body['is_interested'] == true);
  }

  /// Top-level comments, oldest first; each has its reply count.
  Future<List<PostComment>> listComments(String postId, {int limit = 100, int offset = 0}) async {
    final body = await _client.get('/posts/$postId/comments', query: {
      'limit': '$limit',
      'offset': '$offset',
      'threaded': 'true',
    });
    return _comments(body);
  }

  Future<List<PostComment>> listReplies(String postId, String commentId) async =>
      _comments(await _client.get('/posts/$postId/comments/$commentId/replies'));

  /// [parentId]: reply to that comment (replies to replies join its thread).
  Future<PostComment> addComment(String postId, String text, {String? parentId}) async {
    final body = await _client.post('/posts/$postId/comments', {'body': text.trim(), 'parent_id': ?parentId});
    return PostComment.fromJson(Map<String, dynamic>.from(body as Map));
  }

  /// Returns (likeCount, isLiked).
  Future<(int, bool)> setCommentLiked(String postId, String commentId, bool liked) async {
    final path = '/posts/$postId/comments/$commentId/like';
    final body = Map<String, dynamic>.from((liked ? await _client.put(path) : await _client.delete(path)) as Map);
    return ((body['like_count'] as num?)?.toInt() ?? 0, body['is_liked'] == true);
  }

  List<PostComment> _comments(dynamic body) =>
      (body as List).whereType<Map>().map((m) => PostComment.fromJson(Map<String, dynamic>.from(m))).toList();

  Future<void> deleteComment(String postId, String commentId) =>
      _client.delete('/posts/$postId/comments/$commentId');
}
