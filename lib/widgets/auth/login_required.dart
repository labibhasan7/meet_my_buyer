import 'package:flutter/material.dart';
import 'package:meet_my_app_buyer/providers/auth_provider.dart';
import 'package:meet_my_app_buyer/screens/auth/login_screen.dart';
import 'package:meet_my_app_buyer/theme/app_theme.dart';
import 'package:provider/provider.dart';

/// Shows [child] when logged in; otherwise a short prompt with a login button.
/// Use for whole tabs or pages that need an account (Discover, Orders, ...).
class LoginRequired extends StatelessWidget {
  final String title;
  final String message;
  final Widget child;

  const LoginRequired({
    super.key,
    required this.title,
    required this.message,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    if (context.watch<AuthProvider>().isSignedIn) return child;
    return Scaffold(
      appBar: AppBar(title: Text(title), backgroundColor: AppTheme.primaryGold),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 15, height: 1.5, color: Color(0xFF5F6368)),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton(
                    onPressed: () => requireLogin(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryGold,
                      foregroundColor: AppTheme.textPrimary,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text('Log in', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
