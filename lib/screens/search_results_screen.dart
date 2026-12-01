import 'dart:async';

import 'package:flutter/material.dart';
import 'package:meet_my_app_buyer/providers/buyer_profile_provider.dart';
import 'package:provider/provider.dart';
import 'package:meet_my_app_buyer/models/product.dart';
import 'package:meet_my_app_buyer/services/catalog_service.dart';
import 'package:meet_my_app_buyer/theme/app_theme.dart';
import 'package:meet_my_app_buyer/widgets/catalog/paged_product_grid.dart';

/// Product search by name, optionally within one category.
class SearchResultsScreen extends StatefulWidget {
  final String? initialQuery;
  final String? category;
  final bool autofocus;

  const SearchResultsScreen({super.key, this.initialQuery, this.category, this.autofocus = false});

  @override
  State<SearchResultsScreen> createState() => _SearchResultsScreenState();
}

class _SearchResultsScreenState extends State<SearchResultsScreen> {
  final _catalog = CatalogService();
  late final TextEditingController _ctrl;
  late final Future<List<Category>> _categories;
  Timer? _debounce;
  Timer? _recordTimer;

  String _query = '';
  String? _category;

  @override
  void initState() {
    super.initState();
    _query = widget.initialQuery?.trim() ?? '';
    _category = widget.category;
    _ctrl = TextEditingController(text: _query);
    _categories = _catalog.listCategories();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _recordTimer?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    setState(() {}); // Show or hide the clear button.
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () => _submit(value));
  }

  void _submit(String value) {
    _debounce?.cancel();
    final q = value.trim();
    if (q != _query) setState(() => _query = q);
    // A search counts once the buyer stops typing for a moment (or presses
    // search); it adds matching categories to their interests.
    _recordTimer?.cancel();
    if (q.length >= 2) {
      _recordTimer = Timer(const Duration(seconds: 2), () {
        if (mounted) context.read<BuyerProfileProvider>().recordSearch(q);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = _query;
    final category = _category;
    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: AppTheme.primaryGold,
        surfaceTintColor: AppTheme.primaryGold,
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.only(right: 12),
          child: TextField(
            controller: _ctrl,
            autofocus: widget.autofocus,
            textInputAction: TextInputAction.search,
            maxLength: 100,
            onChanged: _onQueryChanged,
            onSubmitted: (v) {
              _submit(v);
              final q = v.trim();
              if (q.length >= 2) {
                _recordTimer?.cancel();
                context.read<BuyerProfileProvider>().recordSearch(q);
              }
            },
            decoration: InputDecoration(
              hintText: category == null ? 'Search products' : 'Search in $category',
              counterText: '',
              isDense: true,
              filled: true,
              fillColor: const Color(0xFFF1F3F4),
              prefixIcon: const Icon(Icons.search, size: 20),
              suffixIcon: _ctrl.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear',
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () {
                        _ctrl.clear();
                        _submit('');
                      },
                    ),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
            ),
          ),
        ),
      ),
      body: PagedProductGrid(
        // A new key reloads the grid from page one when the filters change.
        key: ValueKey('$query|$category'),
        loader: (offset, limit) =>
            _catalog.listProducts(query: query, category: category, offset: offset, limit: limit),
        emptyMessage: query.isEmpty ? 'No products in this category yet.' : 'No products match "$query".',
        header: [
          SliverToBoxAdapter(
            child: FutureBuilder<List<Category>>(
              future: _categories,
              builder: (context, snap) {
                final cats = snap.data ?? const <Category>[];
                if (cats.isEmpty) return const SizedBox(height: 8);
                return SizedBox(
                  height: 52,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
                    children: [
                      _chip('All', category == null, () => setState(() => _category = null)),
                      for (final c in cats)
                        _chip(c.name, category == c.name, () => setState(() => _category = c.name)),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        showCheckmark: false,
        selectedColor: const Color(0xFFFFF4C2),
        backgroundColor: Colors.white,
        side: BorderSide(color: selected ? AppTheme.secondaryGold : const Color(0xFFDADCE0)),
      ),
    );
  }
}
