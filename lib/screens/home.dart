import 'package:flutter/material.dart';
import 'package:meet_my_app_buyer/models/product.dart';
import 'package:meet_my_app_buyer/screens/categories_screen.dart';
import 'package:meet_my_app_buyer/screens/search_results_screen.dart';
import 'package:meet_my_app_buyer/services/catalog_service.dart';
import 'package:meet_my_app_buyer/theme/app_theme.dart';
import 'package:meet_my_app_buyer/widgets/catalog/cart_button.dart';
import 'package:meet_my_app_buyer/widgets/catalog/paged_product_grid.dart';

/// Marketplace home: search, categories and the latest products.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _catalog = CatalogService();
  late Future<List<Category>> _categories;

  @override
  void initState() {
    super.initState();
    _categories = _catalog.listCategories();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackground,
      body: PagedProductGrid(
        loader: (offset, limit) => _catalog.listProducts(offset: offset, limit: limit),
        emptyMessage: 'No products yet. Check back soon.',
        header: [
          const SliverToBoxAdapter(child: _Header()),
          SliverToBoxAdapter(
            child: FutureBuilder<List<Category>>(
              future: _categories,
              builder: (context, snap) {
                final cats = snap.data ?? const <Category>[];
                if (cats.isEmpty) return const SizedBox(height: 8);
                return _CategoryStrip(categories: cats);
              },
            ),
          ),
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                'Latest products',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppTheme.primaryGold,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Expanded(
                    child: Text(
                      'MeetMyProduct',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                    ),
                  ),
                  CartButton(color: AppTheme.textPrimary),
                ],
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const SearchResultsScreen(autofocus: true)),
                    ),
                    child: const SizedBox(
                      height: 44,
                      child: Row(
                        children: [
                          SizedBox(width: 12),
                          Icon(Icons.search, color: Color(0xFF80868B), size: 20),
                          SizedBox(width: 8),
                          Text('Search products', style: TextStyle(color: Color(0xFF80868B), fontSize: 14)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryStrip extends StatelessWidget {
  final List<Category> categories;
  const _CategoryStrip({required this.categories});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.only(top: 12, bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                const Expanded(
                  child: Text('Categories', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => CategoriesScreen(categories: categories)),
                  ),
                  style: TextButton.styleFrom(foregroundColor: AppTheme.secondaryGold),
                  child: const Text('See all', style: TextStyle(fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, i) => ActionChip(
                label: Text(categories[i].name),
                backgroundColor: const Color(0xFFF8F9FA),
                side: const BorderSide(color: Color(0xFFDADCE0)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => SearchResultsScreen(category: categories[i].name)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
