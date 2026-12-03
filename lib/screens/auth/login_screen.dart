import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:meet_my_app_buyer/providers/auth_provider.dart';
import 'package:meet_my_app_buyer/theme/app_theme.dart';
import 'package:provider/provider.dart';

/// Opens the login screen if the buyer isn't logged in yet.
/// Returns true once they are logged in, false if they closed it.
Future<bool> requireLogin(BuildContext context, {String? reason}) async {
  if (context.read<AuthProvider>().isSignedIn) return true;
  final result = await Navigator.of(context).push<bool>(
    MaterialPageRoute(builder: (_) => LoginScreen(reason: reason), fullscreenDialog: true),
  );
  return result == true;
}

/// Log in with email and password, or create an account. A login link by
/// email is still available as an alternative.
/// Closes itself (returning true) as soon as a session starts.
class LoginScreen extends StatefulWidget {
  /// Why login is needed here, e.g. "Log in to place your order."
  final String? reason;

  const LoginScreen({super.key, this.reason});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  /// Supabase allows one email per address every 60 seconds.
  static const int _resendCooldownSeconds = 60;
  static const int _minPassword = 8;

  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  late final AuthProvider _auth;

  bool _signUp = false;
  bool _showPassword = false;
  String? _info;
  String? _sentTo;
  String? _error;
  int _resendIn = 0;
  Timer? _timer;
  bool _closed = false;

  @override
  void initState() {
    super.initState();
    _auth = context.read<AuthProvider>();
    _auth.addListener(_onAuthChanged);
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    _timer?.cancel();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  void _onAuthChanged() {
    if (_closed || !_auth.isSignedIn || !mounted) return;
    _closed = true;
    Navigator.of(context).pop(true);
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _resendIn = _resendCooldownSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted || _resendIn <= 1) {
        t.cancel();
        if (mounted) setState(() => _resendIn = 0);
        return;
      }
      setState(() => _resendIn--);
    });
  }

  String get _email => _emailCtrl.text.trim().toLowerCase();

  void _setMode(bool signUp) {
    setState(() {
      _signUp = signUp;
      _error = null;
      _info = null;
      _confirmCtrl.clear();
    });
    _formKey.currentState?.reset();
  }

  /// Checks only the email field; true (with an error shown) when invalid.
  bool _emailMissing() {
    final emailError = validateEmail(_emailCtrl.text);
    if (emailError == null) return false;
    setState(() => _error = 'Enter your email above first.');
    return true;
  }

  Future<void> _submit() async {
    setState(() {
      _error = null;
      _info = null;
    });
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    if (!_signUp) {
      final error = await _auth.signInWithPassword(_email, _passwordCtrl.text);
      if (mounted && error != null) setState(() => _error = error);
      // On success _onAuthChanged closes this screen.
      return;
    }

    final (error, confirmEmail) = await _auth.signUpWithPassword(_email, _passwordCtrl.text);
    if (!mounted) return;
    if (error != null) {
      setState(() => _error = error);
    } else if (confirmEmail) {
      setState(() {
        _signUp = false;
        _info = 'Account created. Open the confirmation link we emailed to $_email, then log in here.';
      });
    }
  }

  Future<void> _forgotPassword() async {
    setState(() {
      _error = null;
      _info = null;
    });
    if (_emailMissing()) return;
    final error = await _auth.sendPasswordReset(_email);
    if (!mounted) return;
    setState(() {
      if (error != null) {
        _error = error;
      } else {
        _info = 'We emailed a link to $_email. Open it to choose a new password.';
      }
    });
  }

  /// Sends (or resends) a login link instead of using the password.
  Future<void> _send() async {
    setState(() {
      _error = null;
      _info = null;
    });
    final email = _sentTo ?? _email;
    if (_sentTo == null) {
      if (_emailMissing()) return;
      FocusScope.of(context).unfocus();
    }
    final error = await _auth.sendLoginLink(email);
    if (!mounted) return;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    final resent = _sentTo != null;
    setState(() => _sentTo = email);
    _startCooldown();
    if (resent) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('A new login link has been sent.')),
      );
    }
  }

  void _changeEmail() {
    _timer?.cancel();
    _auth.clearLinkError();
    setState(() {
      _sentTo = null;
      _error = null;
      _resendIn = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final busy = auth.isBusy;
    final error = _error ?? auth.linkError;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: AppTheme.primaryGold,
        leading: IconButton(
          icon: const Icon(Icons.close),
          tooltip: 'Close',
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: _sentTo == null
                  ? _buildEmailStep(busy, error)
                  : _buildCheckEmailStep(busy, error),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmailStep(bool busy, String? error) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Title(_signUp ? 'Create account' : 'Log in'),
        const SizedBox(height: 8),
        _Subtitle(
          _signUp
              ? 'Create a buyer account with your email and a password.'
              : widget.reason ?? 'Log in to your buyer account.',
        ),
        const SizedBox(height: 28),
        if (error != null) _ErrorBanner(error),
        if (_info != null) _InfoBanner(_info!),
        Form(
          key: _formKey,
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _emailCtrl,
                  enabled: !busy,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  autocorrect: false,
                  decoration: _inputDecoration('Email', 'you@company.com'),
                  validator: validateEmail,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _passwordCtrl,
                  enabled: !busy,
                  obscureText: !_showPassword,
                  textInputAction: _signUp ? TextInputAction.next : TextInputAction.done,
                  autofillHints: [_signUp ? AutofillHints.newPassword : AutofillHints.password],
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: _inputDecoration(
                    'Password',
                    _signUp ? 'At least $_minPassword characters' : 'Your password',
                  ).copyWith(
                    suffixIcon: IconButton(
                      tooltip: _showPassword ? 'Hide password' : 'Show password',
                      icon: Icon(_showPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                      onPressed: () => setState(() => _showPassword = !_showPassword),
                    ),
                  ),
                  validator: (v) {
                    final value = v ?? '';
                    if (value.isEmpty) return 'Enter your password';
                    if (_signUp && value.length < _minPassword) return 'Use at least $_minPassword characters';
                    return null;
                  },
                  onFieldSubmitted: _signUp ? null : (_) => _submit(),
                ),
                if (_signUp) ...[
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _confirmCtrl,
                    enabled: !busy,
                    obscureText: !_showPassword,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.newPassword],
                    autocorrect: false,
                    enableSuggestions: false,
                    decoration: _inputDecoration('Confirm password', 'Type it again'),
                    validator: (v) => v != _passwordCtrl.text ? 'Passwords do not match' : null,
                    onFieldSubmitted: (_) => _submit(),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (!_signUp)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: busy ? null : _forgotPassword,
              style: TextButton.styleFrom(foregroundColor: AppTheme.secondaryGold),
              child: const Text('Forgot password?', style: TextStyle(fontWeight: FontWeight.w600)),
            ),
          )
        else
          const SizedBox(height: 20),
        _PrimaryButton(label: _signUp ? 'Create account' : 'Log in', busy: busy, onPressed: _submit),
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              _signUp ? 'Already have an account?' : 'New here?',
              style: const TextStyle(fontSize: 13.5, color: Color(0xFF5F6368)),
            ),
            TextButton(
              onPressed: busy ? null : () => _setMode(!_signUp),
              style: TextButton.styleFrom(foregroundColor: AppTheme.textPrimary),
              child: Text(
                _signUp ? 'Log in' : 'Create an account',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        if (!_signUp)
          Center(
            child: TextButton(
              onPressed: busy ? null : _send,
              style: TextButton.styleFrom(foregroundColor: const Color(0xFF5F6368)),
              child: const Text('Email me a login link instead', style: TextStyle(fontSize: 13)),
            ),
          ),
      ],
    );
  }

  Widget _buildCheckEmailStep(bool busy, String? error) {
    final canResend = !busy && _resendIn == 0;
    final device = kIsWeb ? 'in this browser' : 'on this phone';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Title('Check your email'),
        const SizedBox(height: 8),
        Text.rich(
          TextSpan(
            text: 'We sent a login link to ',
            children: [
              TextSpan(
                text: _sentTo,
                style: const TextStyle(fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
              ),
              TextSpan(text: '. Open it $device to continue.'),
            ],
          ),
          style: const TextStyle(fontSize: 14, height: 1.5, color: Color(0xFF5F6368)),
        ),
        const SizedBox(height: 8),
        const _Subtitle("Can't find it? Check your spam or promotions folder.", small: true),
        const SizedBox(height: 28),
        if (error != null) _ErrorBanner(error),
        SizedBox(
          height: 48,
          child: OutlinedButton(
            onPressed: canResend ? _send : null,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.textPrimary,
              side: const BorderSide(color: Color(0xFFDADCE0)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    _resendIn > 0 ? 'Resend link in ${_resendIn}s' : 'Resend login link',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
          ),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: busy ? null : _changeEmail,
          style: TextButton.styleFrom(foregroundColor: AppTheme.secondaryGold),
          child: const Text('Use a different email', style: TextStyle(fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }

  InputDecoration _inputDecoration(String label, String hint) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: color),
        );
    return InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: const Color(0xFFF8F9FA),
      border: border(const Color(0xFFDADCE0)),
      enabledBorder: border(const Color(0xFFDADCE0)),
      focusedBorder: border(AppTheme.secondaryGold),
    );
  }
}

class _Title extends StatelessWidget {
  final String text;
  const _Title(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
    );
  }
}

class _Subtitle extends StatelessWidget {
  final String text;
  final bool small;
  const _Subtitle(this.text, {this.small = false});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(fontSize: small ? 12.5 : 14, height: 1.5, color: const Color(0xFF5F6368)),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;
  const _ErrorBanner(this.message);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFDECEA),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFF5C2BE)),
      ),
      child: Text(message, style: const TextStyle(color: Color(0xFFB3261E), fontSize: 13, height: 1.4)),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  final String label;
  final bool busy;
  final VoidCallback onPressed;
  const _PrimaryButton({required this.label, required this.busy, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ElevatedButton(
        onPressed: busy ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.primaryGold,
          foregroundColor: AppTheme.textPrimary,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
        child: busy
            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
            : Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
      ),
    );
  }
}

class _InfoBanner extends StatelessWidget {
  final String message;
  const _InfoBanner(this.message);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8D6),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFF3E08A)),
      ),
      child: Text(
        message,
        style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13, height: 1.4, fontWeight: FontWeight.w500),
      ),
    );
  }
}

final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

/// Form validator for an email field.
String? validateEmail(String? v) {
  final value = (v ?? '').trim();
  if (value.isEmpty) return 'Enter your email';
  if (!_emailPattern.hasMatch(value)) return 'Enter a valid email';
  return null;
}

/// Shown after opening a "reset password" link: choose a new password.
class SetNewPasswordScreen extends StatefulWidget {
  const SetNewPasswordScreen({super.key});

  @override
  State<SetNewPasswordScreen> createState() => _SetNewPasswordScreenState();
}

class _SetNewPasswordScreenState extends State<SetNewPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final error = await context.read<AuthProvider>().setNewPassword(_passwordCtrl.text);
    if (mounted && error != null) setState(() => _error = error);
  }

  InputDecoration _decoration(String label) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: color),
        );
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: const Color(0xFFF8F9FA),
      border: border(const Color(0xFFDADCE0)),
      enabledBorder: border(const Color(0xFFDADCE0)),
      focusedBorder: border(AppTheme.secondaryGold),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final busy = auth.isBusy;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(backgroundColor: AppTheme.primaryGold, automaticallyImplyLeading: false),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _Title('New password'),
                    const SizedBox(height: 8),
                    _Subtitle('Choose a new password for ${auth.email ?? 'your account'}.'),
                    const SizedBox(height: 28),
                    if (_error != null) _ErrorBanner(_error!),
                    TextFormField(
                      controller: _passwordCtrl,
                      enabled: !busy,
                      obscureText: true,
                      autofillHints: const [AutofillHints.newPassword],
                      textInputAction: TextInputAction.next,
                      decoration: _decoration('New password'),
                      validator: (v) => (v ?? '').length < 8 ? 'Use at least 8 characters' : null,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _confirmCtrl,
                      enabled: !busy,
                      obscureText: true,
                      autofillHints: const [AutofillHints.newPassword],
                      textInputAction: TextInputAction.done,
                      decoration: _decoration('Confirm password'),
                      validator: (v) => v != _passwordCtrl.text ? 'Passwords do not match' : null,
                      onFieldSubmitted: (_) => _save(),
                    ),
                    const SizedBox(height: 20),
                    _PrimaryButton(label: 'Save password', busy: busy, onPressed: _save),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: busy ? null : auth.skipNewPassword,
                      style: TextButton.styleFrom(foregroundColor: const Color(0xFF5F6368)),
                      child: const Text('Not now'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
