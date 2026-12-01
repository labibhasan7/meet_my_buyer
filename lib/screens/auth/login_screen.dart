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

/// Passwordless login: enter email, then open the emailed link.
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
  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  late final AuthProvider _auth;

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

  Future<void> _send() async {
    setState(() => _error = null);
    final email = _sentTo ?? _emailCtrl.text.trim().toLowerCase();
    if (_sentTo == null) {
      if (!_formKey.currentState!.validate()) return;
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
        const _Title('Log in'),
        const SizedBox(height: 8),
        _Subtitle(widget.reason ?? 'Log in or create a buyer account with your email.'),
        const SizedBox(height: 28),
        if (error != null) _ErrorBanner(error),
        Form(
          key: _formKey,
          child: TextFormField(
            controller: _emailCtrl,
            enabled: !busy,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.email],
            autocorrect: false,
            decoration: _inputDecoration('Email', 'you@company.com'),
            validator: (v) {
              final value = (v ?? '').trim();
              if (value.isEmpty) return 'Enter your email';
              if (!_emailPattern.hasMatch(value)) return 'Enter a valid email';
              return null;
            },
            onFieldSubmitted: (_) => _send(),
          ),
        ),
        const SizedBox(height: 20),
        _PrimaryButton(label: 'Send login link', busy: busy, onPressed: _send),
        const SizedBox(height: 16),
        const _Subtitle(
          "We'll email you a secure login link. No password needed. "
          'New emails get an account automatically.',
          small: true,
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
