import 'package:flutter/material.dart';
import 'package:meet_my_app_buyer/theme/app_theme.dart';

/// A simple page for profile sections that are not built yet.
class PlaceholderPage extends StatelessWidget {
  final String title;
  final IconData icon;
  final String message;
  const PlaceholderPage({super.key, required this.title, required this.icon, required this.message});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.softSurface,
      appBar: AppBar(
        backgroundColor: AppTheme.primaryGold,
        surfaceTintColor: AppTheme.primaryGold,
        foregroundColor: AppTheme.textPrimary,
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 48, color: AppTheme.textPrimary),
              const SizedBox(height: 16),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 15, color: Color(0xFF6B665E), height: 1.4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
