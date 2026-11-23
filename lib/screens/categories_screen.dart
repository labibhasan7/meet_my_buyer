import 'package:flutter/material.dart';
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
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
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
          return ListView.separated(
            itemCount: cats.length,
            separatorBuilder: (_, _) => const Divider(height: 1, indent: 16),
            itemBuilder: (context, i) => ListTile(
              title: Text(cats[i].name, style: const TextStyle(fontWeight: FontWeight.w600)),
              trailing: Text(
                cats[i].count == 1 ? '1 product' : '${cats[i].count} products',
                style: const TextStyle(color: Color(0xFF5F6368), fontSize: 13),
              ),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => SearchResultsScreen(category: cats[i].name)),
              ),
            ),
          );
        },
      ),
    );
  }
}
