import 'package:meet_my_app_buyer/models/product.dart';

String? _str(Object? v) {
  if (v is! String) return null;
  final t = v.trim();
  return t.isEmpty ? null : t;
}

int _int(Object? v) => v is num ? v.toInt() : int.tryParse('${v ?? ''}') ?? 0;

/// A seller's post in Discover (GET /posts).
class Post {
  final String id;
  final String sellerId;
  final SellerSummary? seller;
  final String? sellerBusinessType;
  final String? body;
  final List<String> imageUrls;
  final List<Product> products;
  final DateTime? createdAt;
  final int interestedCount;
  final int commentCount;
  final bool isInterested;

  /// The viewer wrote this post (their own store); they can't mark it.
  final bool isMine;

  /// In the For you feed: from a seller the viewer was interested in or ordered from.
  final bool fromKnownSeller;

  const Post({
    required this.id,
    required this.sellerId,
    required this.seller,
    required this.sellerBusinessType,
    required this.body,
    required this.imageUrls,
    required this.products,
    required this.createdAt,
    required this.interestedCount,
    required this.commentCount,
    required this.isInterested,
    required this.isMine,
    required this.fromKnownSeller,
  });

  factory Post.fromJson(Map<String, dynamic> j) {
    final seller = j['seller'];
    return Post(
      id: j['id'] as String,
      sellerId: j['seller_id'] as String,
      seller: SellerSummary.fromJson(seller),
      sellerBusinessType: seller is Map ? _str(seller['business_type']) : null,
      body: _str(j['body']),
      imageUrls: (j['image_urls'] as List?)?.whereType<String>().toList() ?? const [],
      products: (j['products'] as List?)
              ?.whereType<Map>()
              .map((m) => Product.fromJson(Map<String, dynamic>.from(m)))
              .toList() ??
          const [],
      createdAt: DateTime.tryParse('${j['created_at'] ?? ''}')?.toLocal(),
      interestedCount: _int(j['interested_count']),
      commentCount: _int(j['comment_count']),
      isInterested: j['is_interested'] == true,
      isMine: j['is_mine'] == true,
      fromKnownSeller: j['from_known_seller'] == true,
    );
  }

  String get sellerName => seller?.displayName ?? 'Seller';

  Post copyWith({int? interestedCount, int? commentCount, bool? isInterested}) => Post(
        id: id,
        sellerId: sellerId,
        seller: seller,
        sellerBusinessType: sellerBusinessType,
        body: body,
        imageUrls: imageUrls,
        products: products,
        createdAt: createdAt,
        interestedCount: interestedCount ?? this.interestedCount,
        commentCount: commentCount ?? this.commentCount,
        isInterested: isInterested ?? this.isInterested,
        isMine: isMine,
        fromKnownSeller: fromKnownSeller,
      );
}

class PostComment {
  final String id;
  final String body;
  final DateTime? createdAt;
  final String? authorId;
  final String authorName;
  final String? authorLogoUrl;
  final bool authorIsSeller;
  final bool isMine;
  final bool canDelete;

  /// The top-level comment this replies to (null for top-level comments).
  final String? parentId;
  final int likeCount;
  final bool isLiked;
  final int replyCount;

  const PostComment({
    required this.id,
    required this.body,
    required this.createdAt,
    required this.authorId,
    required this.authorName,
    required this.authorLogoUrl,
    required this.authorIsSeller,
    required this.isMine,
    required this.canDelete,
    this.parentId,
    this.likeCount = 0,
    this.isLiked = false,
    this.replyCount = 0,
  });

  PostComment copyWith({int? likeCount, bool? isLiked, int? replyCount}) => PostComment(
        id: id,
        body: body,
        createdAt: createdAt,
        authorId: authorId,
        authorName: authorName,
        authorLogoUrl: authorLogoUrl,
        authorIsSeller: authorIsSeller,
        isMine: isMine,
        canDelete: canDelete,
        parentId: parentId,
        likeCount: likeCount ?? this.likeCount,
        isLiked: isLiked ?? this.isLiked,
        replyCount: replyCount ?? this.replyCount,
      );

  factory PostComment.fromJson(Map<String, dynamic> j) {
    final author = j['author'] is Map ? Map<String, dynamic>.from(j['author'] as Map) : const <String, dynamic>{};
    return PostComment(
      id: j['id'] as String,
      body: _str(j['body']) ?? '',
      createdAt: DateTime.tryParse('${j['created_at'] ?? ''}')?.toLocal(),
      authorId: _str(author['id']),
      authorName: _str(author['name']) ?? 'Buyer',
      authorLogoUrl: _str(author['logo_url']),
      authorIsSeller: author['is_seller'] == true,
      isMine: j['is_mine'] == true,
      canDelete: j['can_delete'] == true,
      parentId: _str(j['parent_id']),
      likeCount: _int(j['like_count']),
      isLiked: j['is_liked'] == true,
      replyCount: _int(j['reply_count']),
    );
  }
}
