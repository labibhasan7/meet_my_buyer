import 'package:flutter/foundation.dart';
import 'package:meet_my_app_buyer/models/buyer_profile.dart';
import 'package:meet_my_app_buyer/services/buyer_profile_service.dart';

/// The signed-in buyer's district and interests. Loaded after login; used
/// for the first-login questions and to personalise feeds.
class BuyerProfileProvider extends ChangeNotifier {
  BuyerProfileProvider({BuyerProfileService? service}) : _service = service ?? BuyerProfileService();

  final BuyerProfileService _service;
  String? _userId;
  BuyerProfile? _profile;
  bool _loading = false;
  String? _error;
  String? _lastSearch;

  /// Bumps whenever interests or district change, so feeds can reload.
  int _version = 0;

  BuyerProfile? get profile => _profile;
  bool get isLoading => _loading;
  String? get error => _error;
  int get version => _version;
  bool get hasTaste => _profile?.hasTaste ?? false;

  /// True once loaded for a buyer who hasn't answered or skipped the
  /// first-login questions.
  bool get needsOnboarding => _userId != null && _profile != null && !_profile!.onboarded;

  /// Called whenever the login changes.
  void setUser(String? userId) {
    if (userId == _userId) return;
    _userId = userId;
    _profile = null;
    _error = null;
    _lastSearch = null;
    _version++;
    notifyListeners();
    if (userId != null) refresh();
  }

  Future<void> refresh() async {
    final userId = _userId;
    if (userId == null || _loading) return;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final p = await _service.get();
      if (_userId == userId) _profile = p;
    } catch (e) {
      // Missing tables or offline: no onboarding prompt, no personalisation.
      if (_userId == userId) _error = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<String?> _apply(Future<BuyerProfile> Function() action) async {
    try {
      _profile = await action();
      _version++;
      notifyListeners();
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  /// Saves the first-login answers (either may be skipped) and marks done.
  Future<String?> finishOnboarding({required List<String> interests, String? district}) => _apply(() async {
        if (interests.isNotEmpty) await _service.setPickedInterests(interests);
        return _service.update(district: district, onboarded: true);
      });

  Future<String?> setDistrict(String? district) => _apply(() => _service.update(district: district ?? ''));

  Future<String?> setPickedInterests(List<String> categories) =>
      _apply(() => _service.setPickedInterests(categories));

  Future<String?> removeInterest(String category) => _apply(() => _service.removeInterest(category));

  Future<String?> clearSearchHistory() => _apply(() async {
        await _service.clearSearchHistory();
        return _service.get();
      });

  /// Records a search (best effort) so matching categories join the
  /// interests. Repeats of the same query in a row are ignored.
  Future<void> recordSearch(String query) async {
    final q = query.trim();
    if (_userId == null || q.length < 2 || q.toLowerCase() == _lastSearch) return;
    _lastSearch = q.toLowerCase();
    try {
      await _service.recordSearch(q);
      _profile = await _service.get();
      _version++;
      notifyListeners();
    } catch (e) {
      debugPrint('recordSearch ignored error: $e');
    }
  }
}
