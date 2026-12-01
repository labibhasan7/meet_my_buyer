import 'package:flutter/material.dart';
import 'package:meet_my_app_buyer/widgets/catalog/category_tile.dart';
import 'package:meet_my_app_buyer/core/bd_districts.dart';
import 'package:meet_my_app_buyer/models/product.dart';
import 'package:meet_my_app_buyer/providers/buyer_profile_provider.dart';
import 'package:meet_my_app_buyer/services/catalog_service.dart';
import 'package:meet_my_app_buyer/services/location_service.dart';
import 'package:meet_my_app_buyer/theme/app_theme.dart';
import 'package:meet_my_app_buyer/widgets/profile/district_picker.dart';
import 'package:provider/provider.dart';

/// Categories offered even before any product uses them (the seller app's
/// starting list).
const List<String> defaultCategories = [
  'Electronics',
  'Mobile Phones',
  'Clothing',
  'Home & Garden',
  'Automotive',
  'Industrial',
];

/// Categories to choose from: those with products (most first, with a
/// photo), then the defaults, without duplicates.
Future<List<Category>> loadInterestChoices() async {
  List<Category> live = const [];
  try {
    live = await CatalogService().listCategories(includeEmpty: true);
  } catch (_) {}
  final out = <Category>[...live];
  for (final name in defaultCategories) {
    if (!out.any((o) => o.name.toLowerCase() == name.toLowerCase())) out.add(Category(name, 0));
  }
  return out;
}

/// After the first login: pick interests, then allow location for the
/// district. Both steps can be skipped; answers can be changed in Profile.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _location = LocationService();
  late final Future<List<Category>> _choices = loadInterestChoices();
  final Set<String> _picked = {};
  int _step = 0;
  District? _district;
  bool _locating = false;
  bool _saving = false;
  String? _locationProblem;
  String? _error;

  Future<void> _useLocation() async {
    setState(() {
      _locating = true;
      _locationProblem = null;
    });
    final result = await _location.detectDistrict();
    if (!mounted) return;
    setState(() {
      _locating = false;
      _district = result.district ?? _district;
      _locationProblem = result.problem;
    });
  }

  Future<void> _chooseDistrict() async {
    final d = await showDistrictPicker(context, current: _district?.name);
    if (d != null && mounted) setState(() => _district = d);
  }

  Future<void> _finish({bool skipAll = false}) async {
    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await context.read<BuyerProfileProvider>().finishOnboarding(
          interests: skipAll ? const [] : _picked.toList(),
          district: skipAll ? null : _district?.name,
        );
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _saving = false;
        _error = error;
      });
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 12, 0),
                child: Row(
                  children: [
                    for (var i = 0; i < 2; i++)
                      Container(
                        width: i == _step ? 22 : 8,
                        height: 8,
                        margin: const EdgeInsets.only(right: 6),
                        decoration: BoxDecoration(
                          color: i == _step ? AppTheme.tierHighlight : AppTheme.hairline,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    const Spacer(),
                    TextButton(
                      onPressed: _saving ? null : () => _finish(skipAll: true),
                      style: TextButton.styleFrom(foregroundColor: const Color(0xFF6B665E)),
                      child: const Text('Skip'),
                    ),
                  ],
                ),
              ),
              Expanded(child: _step == 0 ? _interestsStep() : _areaStep()),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(_error!, style: const TextStyle(color: Color(0xFFB3261E), fontSize: 13)),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
                child: Row(
                  children: [
                    if (_step == 1)
                      Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: OutlinedButton(
                          onPressed: _saving ? null : () => setState(() => _step = 0),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.textPrimary,
                            minimumSize: const Size(96, 54),
                            side: const BorderSide(color: AppTheme.hairline, width: 1.5),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                          child: const Text('Back', style: TextStyle(fontWeight: FontWeight.w700)),
                        ),
                      ),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _saving ? null : (_step == 0 ? () => setState(() => _step = 1) : _finish),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.tierHighlight,
                          foregroundColor: AppTheme.textPrimary,
                          elevation: 0,
                          minimumSize: const Size(0, 54),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        child: _saving
                            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.2))
                            : Text(
                                _step == 0 ? (_picked.isEmpty ? 'Not now' : 'Continue') : 'Finish',
                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _title(String title, String subtitle) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppTheme.textPrimary)),
          const SizedBox(height: 8),
          Text(subtitle, style: const TextStyle(fontSize: 14, height: 1.5, color: Color(0xFF55514A))),
        ],
      );

  Widget _interestsStep() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
      children: [
        _title(
          'What do you buy?',
          'Pick the products you are interested in. We will show these first on Home and in Discover. '
              'Your searches also add to this list. You can change it any time in Profile.',
        ),
        const SizedBox(height: 22),
        FutureBuilder<List<Category>>(
          future: _choices,
          builder: (context, snap) {
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            return Wrap(
              spacing: 6,
              runSpacing: 14,
              children: [
                for (final c in snap.data!)
                  CategoryTile(
                    name: c.name,
                    imageUrl: c.imageUrl,
                    size: 72,
                    selected: _picked.contains(c.name),
                    onTap: () => setState(() => _picked.contains(c.name) ? _picked.remove(c.name) : _picked.add(c.name)),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _areaStep() {
    final d = _district;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
      children: [
        _title(
          'Where are you?',
          'We show sellers in your district first, then the rest of your division. '
              'Your location is only used to find your district; the exact location is never saved.',
        ),
        const SizedBox(height: 22),
        if (d != null)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: AppTheme.priceSurface, borderRadius: BorderRadius.circular(16)),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(d.name,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppTheme.textPrimary)),
                      Text('${d.division} division', style: const TextStyle(fontSize: 13, color: Color(0xFF6B665E))),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: _chooseDistrict,
                  style: TextButton.styleFrom(foregroundColor: AppTheme.priceText),
                  child: const Text('Change', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),
        if (d == null) ...[
          SizedBox(
            height: 54,
            child: ElevatedButton(
              onPressed: _locating ? null : _useLocation,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.textPrimary,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: _locating
                  ? const SizedBox(
                      width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white))
                  : const Text('Allow location', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 50,
            child: OutlinedButton(
              onPressed: _locating ? null : _chooseDistrict,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.textPrimary,
                side: const BorderSide(color: AppTheme.hairline, width: 1.5),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: const Text('Choose district myself', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ),
        ],
        if (_locationProblem != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(_locationProblem!, style: const TextStyle(fontSize: 13, color: Color(0xFFB3261E))),
          ),
      ],
    );
  }
}
