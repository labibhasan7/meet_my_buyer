import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:meet_my_app_buyer/models/buyer_details.dart';
import 'package:meet_my_app_buyer/services/auth_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthChangeEvent, AuthState;

/// Owns the buyer's login session and saved checkout details.
///
/// Browsing works without login; checkout, orders, Discover and seller pages
/// ask for it (see `requireLogin`).
///
/// Action methods return `null` on success or a user-facing error message.
class AuthProvider extends ChangeNotifier {
  AuthProvider({AuthService? authService}) : _authService = authService ?? AuthService() {
    _subscription = _authService.onAuthStateChange.listen(
      _onAuthStateChange,
      // Errors from an opened email link (expired, already used, ...).
      onError: (Object error) {
        _linkError = AuthService.describe(error);
        notifyListeners();
      },
    );
  }

  final AuthService _authService;
  late final StreamSubscription<AuthState> _subscription;

  String? _linkError;
  bool _isBusy = false;

  bool get isSignedIn => _authService.currentSession != null;
  String? get userId => _authService.currentUser?.id;
  String? get email => _authService.currentUser?.email;

  /// Details saved from a previous checkout (empty if none yet).
  BuyerDetails get buyerDetails =>
      BuyerDetails.fromMetadata(_authService.currentUser?.userMetadata);

  /// Why the last opened login link failed, if it did.
  String? get linkError => _linkError;

  /// True while a login or save request is in flight.
  bool get isBusy => _isBusy;

  void clearLinkError() {
    if (_linkError == null) return;
    _linkError = null;
    notifyListeners();
  }

  /// True after the buyer opened a "reset password" link: they are logged
  /// in and should choose a new password.
  bool _needsNewPassword = false;
  bool get needsNewPassword => _needsNewPassword && isSignedIn;

  void _onAuthStateChange(AuthState state) {
    if (state.session != null) _linkError = null;
    if (state.event == AuthChangeEvent.passwordRecovery) _needsNewPassword = true;
    if (state.session == null) _needsNewPassword = false;
    notifyListeners();
  }

  Future<String?> signInWithPassword(String email, String password) {
    _linkError = null;
    return _run(() => _authService.signInWithPassword(email, password));
  }

  /// Returns (error, confirmEmail): confirmEmail is true when the account was
  /// created but Supabase wants the email confirmed before logging in.
  Future<(String?, bool)> signUpWithPassword(String email, String password) async {
    _linkError = null;
    var loggedIn = false;
    final error = await _run(() async {
      loggedIn = await _authService.signUpWithPassword(email, password);
    });
    return (error, error == null && !loggedIn);
  }

  Future<String?> sendPasswordReset(String email) => _run(() => _authService.sendPasswordReset(email));

  Future<String?> setNewPassword(String password) async {
    final error = await _run(() => _authService.updatePassword(password));
    if (error == null) {
      _needsNewPassword = false;
      notifyListeners();
    }
    return error;
  }

  /// Keep the current password (closes the "new password" screen).
  void skipNewPassword() {
    _needsNewPassword = false;
    notifyListeners();
  }

  /// Emails a login link (creates the account on first use). The session
  /// starts when the user opens the link.
  Future<String?> sendLoginLink(String email) {
    _linkError = null;
    return _run(() => _authService.sendLoginLink(email));
  }

  /// Remembers the buyer's checkout details for next time.
  Future<String?> saveBuyerDetails(BuyerDetails details) {
    if (details == buyerDetails) return Future.value(null);
    return _run(() => _authService.saveBuyerDetails(details));
  }

  Future<void> signOut() async {
    _needsNewPassword = false;
    try {
      await _authService.signOut();
    } catch (_) {
      // The local session is cleared even if the server call fails.
    }
  }

  Future<String?> _run(Future<void> Function() action) async {
    _isBusy = true;
    notifyListeners();
    try {
      await action();
      return null;
    } on AuthFailure catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
