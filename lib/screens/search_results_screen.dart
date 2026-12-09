import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:meet_my_app_buyer/providers/buyer_profile_provider.dart';
import 'package:provider/provider.dart';
import 'package:meet_my_app_buyer/models/product.dart';
import 'package:meet_my_app_buyer/services/catalog_service.dart';
import 'package:meet_my_app_buyer/theme/app_theme.dart';
import 'package:meet_my_app_buyer/widgets/catalog/paged_product_grid.dart';
import 'package:meet_my_app_buyer/widgets/catalog/photo_search_button.dart';

/// Product search by name or by photo, optionally within one category.
class SearchResultsScreen extends StatefulWidget {
  final String? initialQuery;
  final String? category;
  final bool autofocus;

  /// Start with a search by this photo.
  final XFile? photo;

  const SearchResultsScreen({super.key, this.initialQuery, this.category, this.autofocus = false, this.photo});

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

  // Search by photo. While _photo is set the grid shows photo matches
  // instead of name matches.
  XFile? _photo;
  Uint8List? _photoBytes;
  PhotoSearchResult? _photoResult;
  String? _photoError;
  int _photoRun = 0;

  /// No product name matched the photo, so its category is shown instead.
  bool _photoFallback = false;

  @override
  void initState() {
    super.initState();
    _query = widget.initialQuery?.trim() ?? '';
    _category = widget.category;
    _ctrl = TextEditingController(text: _query);
    _categories = _catalog.listCategories();
    if (widget.photo != null) _searchPhoto(widget.photo!);
  }

  Future<void> _pickPhoto() async {
    FocusScope.of(context).unfocus();
    final photo = await pickSearchPhoto(context);
    if (photo != null && mounted) _searchPhoto(photo);
  }

  Future<void> _searchPhoto(XFile photo) async {
    final run = ++_photoRun;
    _debounce?.cancel();
    _recordTimer?.cancel();
    _ctrl.clear();
    setState(() {
      _query = '';
      _photo = photo;
      _photoBytes = null;
      _photoResult = null;
      _photoError = null;
      _photoFallback = false;
    });
    try {
      final bytes = await photo.readAsBytes();
      if (!mounted || run != _photoRun) return;
      setState(() => _photoBytes = bytes);
      final result = await _catalog.describePhoto(photo);
      if (!mounted || run != _photoRun) return;
      setState(() => _photoResult = result);
      if (result.label.length >= 2) context.read<BuyerProfileProvider>().recordSearch(result.label);
    } catch (e) {
      if (!mounted || run != _photoRun) return;
      setState(() => _photoError = e.toString());
    }
  }

  void _clearPhoto() {
    _photoRun++;
    setState(() {
      _photo = null;
      _photoBytes = null;
      _photoResult = null;
      _photoError = null;
      _photoFallback = false;
    });
  }

  Future<List<Product>> _loadPhotoMatches(PhotoSearchResult result, String? category, int offset, int limit) async {
    if (_photoFallback) {
      return _catalog.listProducts(category: result.category, offset: offset, limit: limit);
    }
    final page = result.keywords.isEmpty
        ? const <Product>[]
        : await _catalog.listProducts(anyOf: result.keywords, category: category, offset: offset, limit: limit);
    if (offset == 0 && page.isEmpty && category == null && result.category != null) {
      // Nothing named like it: show the products in its category instead.
      if (mounted) setState(() => _photoFallback = true);
      return _catalog.listProducts(category: result.category, offset: 0, limit: limit);
    }
    return page;
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _recordTimer?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    if (_photo != null && value.trim().isNotEmpty) _clearPhoto();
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
                  ? PhotoSearchButton(onPressed: _pickPhoto)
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
      body: _photo != null
          ? _photoBody(category)
          : _grid(
              // A new key reloads the grid from page one when the filters change.
              key: ValueKey('$query|$category'),
              loader: (offset, limit) =>
                  _catalog.listProducts(query: query, category: category, offset: offset, limit: limit),
              emptyMessage: query.isEmpty ? 'No products in this category yet.' : 'No products match "$query".',
            ),
    );
  }

  Widget _photoBody(String? category) {
    final result = _photoResult;
    if (result == null) {
      return ListView(children: [_photoHeader()]);
    }
    return _grid(
      key: ValueKey('photo|$_photoRun|$category'),
      loader: (offset, limit) => _loadPhotoMatches(result, category, offset, limit),
      emptyMessage: result.keywords.isEmpty
          ? "Couldn't recognise a product in this photo. Try a clearer photo of just the product."
          : 'No products look like this yet.',
      top: _photoHeader(),
    );
  }

  Widget _photoHeader() {
    final result = _photoResult;
    final error = _photoError;
    final String title;
    final String? subtitle;
    if (error != null) {
      title = error;
      subtitle = null;
    } else if (result == null) {
      title = 'Looking at your photo…';
      subtitle = 'This can take a few seconds.';
    } else {
      title = result.label.isEmpty ? 'Results for your photo' : 'Looks like: ${result.label}';
      subtitle = _photoFallback
          ? 'No exact matches, showing ${result.category} products.'
          : (result.keywords.isEmpty ? null : 'Matching ${result.keywords.join(', ')}');
    }
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.hairline),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              width: 56,
              height: 56,
              child: _photoBytes == null
                  ? const ColoredBox(color: AppTheme.softSurface)
                  : Image.memory(_photoBytes!, fit: BoxFit.cover, gaplessPlayback: true),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: error != null ? Colors.red.shade700 : AppTheme.textPrimary,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: Color(0xFF5F6368)),
                  ),
                ],
                if (error != null)
                  TextButton(
                    style: TextButton.styleFrom(padding: EdgeInsets.zero, visualDensity: VisualDensity.compact),
                    onPressed: () => _searchPhoto(_photo!),
                    child: const Text('Try again'),
                  ),
              ],
            ),
          ),
          if (result == null && error == null)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else ...[
            IconButton(tooltip: 'Another photo', icon: const Icon(Icons.photo_camera_outlined), onPressed: _pickPhoto),
            IconButton(tooltip: 'Clear photo', icon: const Icon(Icons.close), onPressed: _clearPhoto),
          ],
        ],
      ),
    );
  }

  Widget _grid({required Key key, required ProductPageLoader loader, required String emptyMessage, Widget? top}) {
    final category = _category;
    return PagedProductGrid(
      key: key,
      loader: loader,
      emptyMessage: emptyMessage,
      header: [
        if (top != null) SliverToBoxAdapter(child: top),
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
                    _chip('All', category == null, () => _setCategory(null)),
                    for (final c in cats) _chip(c.name, category == c.name, () => _setCategory(c.name)),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  void _setCategory(String? category) => setState(() {
    _category = category;
    _photoFallback = false;
  });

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
