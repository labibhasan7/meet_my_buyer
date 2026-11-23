import 'package:flutter/material.dart';
import 'package:meet_my_app_buyer/services/post_service.dart';
import 'package:meet_my_app_buyer/theme/app_theme.dart';
import 'package:meet_my_app_buyer/widgets/catalog/cart_button.dart';
import 'package:meet_my_app_buyer/widgets/discover/paged_post_list.dart';

/// Discover: sellers' posts, For you first (sellers the buyer marked
/// Interested or ordered from), then everything else, newest first.
/// Wrapped in LoginRequired by the navbar.
class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  final _posts = PostService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: const Text('Discover', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        actions: const [CartButton(), SizedBox(width: 4)],
      ),
      body: PagedPostList(
        loader: (offset, limit) => _posts.listPosts(offset: offset, limit: limit),
        emptyMessage: 'No posts from sellers yet.',
        header: const [
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 12, 16, 10),
              child: Text(
                'Posts from sellers you are interested in or have ordered from come first.',
                style: TextStyle(fontSize: 12.5, color: Color(0xFF5F6368)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
