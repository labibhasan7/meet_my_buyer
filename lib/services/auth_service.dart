import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:meet_my_app_buyer/models/buyer_details.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// A user-facing auth error message.
class AuthFailure implements Exception {
  final String message;
  const AuthFailure(this.message);

  @override
  String toString() => message;
}

/// Passwordless email login via Supabase magic links, using Supabase's
/// default email templates (no custom SMTP).
///
/// The buyer enters their email and taps the link we send. The link opens
/// the app through [redirectUrl]; supabase_flutter exchanges it for a
/// session and fires [onAuthStateChange]. New emails get an account
/// automatically, so sign-up and login are the same flow.
///
/// Logging in never calls the backend: a buyer must not hit /me, which
/// would create a seller account.
class AuthService {
  AuthService({GoTrueClient? auth}) : _authOverride = auth;

  /// Custom URL scheme the email link opens. Registered in
  /// AndroidManifest.xml and ios/Runner/Info.plist, and must be listed in
  /// Supabase -> Authentication -> URL Configuration -> Redirect URLs.
  static const String mobileRedirectUrl = 'io.meetmyproduct.buyer://login-callback';

  /// Fixed (never user-supplied) so it can't be abused as an open redirect.
  /// On web the link returns to the origin the app is served from.
  static String get redirectUrl => kIsWeb ? Uri.base.origin : mobileRedirectUrl;

  final GoTrueClient? _authOverride;
  GoTrueClient get _auth => _authOverride ?? Supabase.instance.client.auth;

  Session? get currentSession => _auth.currentSession;
  User? get currentUser => _auth.currentUser;
  Stream<AuthState> get onAuthStateChange => _auth.onAuthStateChange;

  /// Emails a login link, creating the account if it doesn't exist yet.
  Future<void> sendLoginLink(String email) async {
    try {
      await _auth.signInWithOtp(
        email: email,
        emailRedirectTo: redirectUrl,
        shouldCreateUser: true,
      );
    } on AuthException catch (e) {
      throw AuthFailure(describe(e));
    }
  }

  /// Saves the buyer's checkout details in their auth user metadata.
  Future<BuyerDetails> saveBuyerDetails(BuyerDetails details) async {
    try {
      final res = await _auth.updateUser(
        UserAttributes(data: {BuyerDetails.metadataKey: details.toJson()}),
      );
      return BuyerDetails.fromMetadata(res.user?.userMetadata);
    } on AuthException catch (e) {
      throw AuthFailure(describe(e));
    }
  }

  Future<void> signOut() => _auth.signOut();

  /// Turns any auth error (from a request or from an opened email link)
  /// into a message for the user.
  static String describe(Object error) {
    if (error is AuthRetryableFetchException) {
      return 'Could not reach the server. Check your connection.';
    }
    // The link was opened somewhere other than where it was requested, so the
    // one-time secret saved at request time isn't there.
    if (error is AuthPKCEGrantCodeExchangeError ||
        (error is AuthException && error.message.toLowerCase().contains('code verifier'))) {
      return kIsWeb
          ? 'Open the login link in the same browser where you requested it, '
              'or request a new link here.'
          : 'Open the login link on the same phone where you requested it, '
              'or request a new link here.';
    }
    if (error is! AuthException) return 'Something went wrong. Please try again.';

    // Links carry `error_code` (e.g. otp_expired), which gotrue stores in
    // `statusCode`; API errors use `code`.
    final code = error.code ?? '';
    final urlCode = error.statusCode ?? '';
    if (urlCode == 'otp_expired' || code == 'otp_expired' || code == 'flow_state_expired') {
      return 'This login link has expired or was already used. Request a new one.';
    }
    if (code == 'flow_state_not_found' || code == 'bad_code_verifier') {
      return 'This login link is no longer valid. Request a new one from this device.';
    }
    switch (code) {
      case 'over_email_send_rate_limit':
      case 'over_request_rate_limit':
        return 'Too many emails requested. Please wait a minute and try again.';
      case 'email_address_invalid':
        return 'Please enter a valid email address.';
      case 'signup_disabled':
      case 'otp_disabled':
        return 'New sign-ups are currently disabled.';
      case 'access_denied':
        return 'This login link is invalid or has expired. Request a new one.';
    }
    return error.message;
  }
}
