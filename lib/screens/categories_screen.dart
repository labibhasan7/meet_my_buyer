import 'package:flutter/material.dart';
import 'package:meet_my_app_buyer/theme/app_theme.dart';
import 'package:meet_my_app_buyer/widgets/catalog/category_tile.dart';
import 'package:meet_my_app_buyer/models/product.dart';
import 'package:meet_my_app_buyer/screens/search_results_screen.dart';
import 'package:meet_my_app_buyer/services/catalog_service.dart';

/// All categories that currently have products.
class CategoriesScreen extends StatefulWidget {
  /// Already-loaded categories, shown immediately; refreshed in the background.
  final List<Category>? categories;

  const CategoriesScreen({super.key, this.categories});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  final _catalog = CatalogService();
  late Future<List<Category>> _future;

  @override
  void initState() {
    super.initState();
    _future = _catalog.listCategories();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppTheme.primaryGold,
        surfaceTintColor: AppTheme.primaryGold,
        title: const Text('Categories', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
      ),
      backgroundColor: Colors.white,
      body: FutureBuilder<List<Category>>(
        future: _future,
        initialData: widget.categories,
        builder: (context, snap) {
          final cats = snap.data;
          if (cats == null) {
            if (snap.hasError) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(snap.error.toString()),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: () => setState(() => _future = _catalog.listCategories()),
                      child: const Text('Try again'),
                    ),
                  ],
                ),
              );
            }
            return const Center(child: CircularProgressIndicator());
          }
          if (cats.isEmpty) {
            return const Center(child: Text('No categories yet.', style: TextStyle(color: Color(0xFF5F6368))));
          }
          return GridView.builder(
            padding: const EdgeInsets.fromLTRB(12, 16, 12, 24),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 110,
              mainAxisSpacing: 14,
              crossAxisSpacing: 8,
              childAspectRatio: 0.72,
            ),
            itemCount: cats.length,
            itemBuilder: (context, i) => Column(
              children: [
                CategoryTile(
                  name: cats[i].name,
                  imageUrl: cats[i].imageUrl,
                  size: 76,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => SearchResultsScreen(category: cats[i].name)),
                  ),
                ),
                Text(
                  cats[i].count == 1 ? '1 product' : '${cats[i].count} products',
                  style: const TextStyle(color: Color(0xFF6B665E), fontSize: 11.5),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
