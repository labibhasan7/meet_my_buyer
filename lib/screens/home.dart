import 'package:flutter/material.dart';
import 'package:meet_my_app_buyer/screens/rfq/my_rfqs_screen.dart';
import 'package:meet_my_app_buyer/providers/auth_provider.dart';
import 'package:meet_my_app_buyer/providers/buyer_profile_provider.dart';
import 'package:provider/provider.dart';
import 'package:meet_my_app_buyer/widgets/catalog/category_tile.dart';
import 'package:meet_my_app_buyer/models/product.dart';
import 'package:meet_my_app_buyer/models/store.dart';
import 'package:meet_my_app_buyer/screens/categories_screen.dart';
import 'package:meet_my_app_buyer/screens/search_results_screen.dart';
import 'package:meet_my_app_buyer/services/catalog_service.dart';
import 'package:meet_my_app_buyer/theme/app_theme.dart';
import 'package:meet_my_app_buyer/screens/notifications_screen.dart';
import 'package:meet_my_app_buyer/widgets/catalog/paged_product_grid.dart';
import 'package:meet_my_app_buyer/widgets/catalog/paged_store_list.dart';
import 'package:meet_my_app_buyer/widgets/catalog/photo_search_button.dart';
import 'package:meet_my_app_buyer/widgets/catalog/promo_slider.dart';

/// Marketplace home: search, promo slider, and three tabs — Products (with
/// categories), Manufacturers and Wholesalers.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

enum _HomeTab { products, manufacturers, wholesalers }

class _HomeScreenState extends State<HomeScreen> {
  final _catalog = CatalogService();
  late final Future<List<Category>> _categories;
  late final Future<List<PromoBanner>> _banners;
  _HomeTab _tab = _HomeTab.products;

  @override
  void initState() {
    super.initState();
    _categories = _catalog.listCategories();
    _banners = _catalog.listBanners();
  }

  List<Widget> _header(String title) => [
        SliverToBoxAdapter(
          child: _Header(selected: _tab, onSelected: (t) => setState(() => _tab = t)),
        ),
        SliverToBoxAdapter(child: PromoSlider(banners: _banners)),
        if (_tab == _HomeTab.products)
          SliverToBoxAdapter(
            child: FutureBuilder<List<Category>>(
              future: _categories,
              builder: (context, snap) {
                final cats = snap.data ?? const <Category>[];
                if (cats.isEmpty) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: _CategoryStrip(categories: cats),
                );
              },
            ),
          ),
        if (_tab == _HomeTab.products) const SliverToBoxAdapter(child: _RfqBanner()),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              title,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
            ),
          ),
        ),
      ];

  @override
  Widget build(BuildContext context) {
    final signedIn = context.select<AuthProvider, bool>((a) => a.isSignedIn);
    // Bumps when interests or district change, so the lists reload.
    final tasteVersion = context.select<BuyerProfileProvider, int>((p) => p.version);
    final hasTaste = context.select<BuyerProfileProvider, bool>((p) => p.hasTaste);
    final forYou = signedIn && hasTaste;
    final Widget body = switch (_tab) {
      _HomeTab.products => PagedProductGrid(
          key: ValueKey('products-$forYou-$tasteVersion'),
          loader: (offset, limit) => _catalog.listProducts(offset: offset, limit: limit, forYou: forYou),
          emptyMessage: 'No products yet. Check back soon.',
          header: _header(forYou ? 'For you' : 'Latest products'),
        ),
      _HomeTab.manufacturers => PagedStoreList(
          key: ValueKey('manufacturers-$forYou-$tasteVersion'),
          kind: StoreKind.manufacturer,
          forYou: forYou,
          header: _header('Manufacturers'),
        ),
      _HomeTab.wholesalers => PagedStoreList(
          key: ValueKey('wholesalers-$forYou-$tasteVersion'),
          kind: StoreKind.wholesaler,
          forYou: forYou,
          header: _header('Wholesalers and distributors'),
        ),
    };
    return Scaffold(backgroundColor: AppTheme.scaffoldBackground, body: body);
  }
}

class _Header extends StatelessWidget {
  final _HomeTab selected;
  final ValueChanged<_HomeTab> onSelected;
  const _Header({required this.selected, required this.onSelected});

  static const _labels = {
    _HomeTab.products: 'Products',
    _HomeTab.manufacturers: 'Manufacturers',
    _HomeTab.wholesalers: 'Wholesalers',
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppTheme.primaryGold,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(right: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Image(
                          image: AssetImage('assets/images/logo_navy.png'),
                          height: 34,
                          fit: BoxFit.contain,
                          semanticLabel: 'MeetMyProduct',
                        ),
                      ),
                    ),
                    NotificationBell(background: Color(0x33FFFFFF)),
                  ],
                ),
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
                    child: SizedBox(
                      height: 44,
                      child: Row(
                        children: [
                          const SizedBox(width: 12),
                          const Icon(Icons.search, color: Color(0xFF80868B), size: 20),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text('Search products', style: TextStyle(color: Color(0xFF80868B), fontSize: 14)),
                          ),
                          PhotoSearchButton(
                            color: const Color(0xFF5F6368),
                            onPressed: () async {
                              final photo = await pickSearchPhoto(context);
                              if (photo == null || !context.mounted) return;
                              Navigator.of(context).push(
                                MaterialPageRoute(builder: (_) => SearchResultsScreen(photo: photo)),
                              );
                            },
                          ),
                          const SizedBox(width: 2),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  for (final tab in _HomeTab.values)
                    InkWell(
                      onTap: () => onSelected(tab),
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(0, 8, 0, 8),
                        margin: const EdgeInsets.only(right: 22),
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: tab == selected ? AppTheme.textPrimary : Colors.transparent,
                              width: 3,
                            ),
                          ),
                        ),
                        child: Text(
                          _labels[tab]!,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: tab == selected ? FontWeight.w800 : FontWeight.w500,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                    ),
                ],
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
            height: 112,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (context, i) => CategoryTile(
                name: categories[i].name,
                imageUrl: categories[i].imageUrl,
                size: 64,
                onTap: () => Navigator.of(context).push(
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

/// "Can't find it? Request a quote" — opens the RFQ form.
class _RfqBanner extends StatelessWidget {
  const _RfqBanner();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => openCreateRfq(context),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.hairline),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(color: AppTheme.brand, borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.request_quote_outlined, color: AppTheme.textPrimary),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Request a quote',
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: AppTheme.textPrimary)),
                      SizedBox(height: 2),
                      Text('Tell sellers what you need and your target price',
                          style: TextStyle(fontSize: 12.5, color: Color(0xFF5F6368))),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: Color(0xFF80868B)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
