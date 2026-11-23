import 'package:flutter/material.dart';
import 'package:meet_my_app_buyer/theme/app_theme.dart';

/// Placeholder until messaging has a backend.
class MessagesScreen extends StatelessWidget {
  const MessagesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: const Text('Messages', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
      ),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Messaging is coming soon',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
              ),
              SizedBox(height: 8),
              Text(
                'Until then, contact sellers by phone from their store page or your order, '
                'or comment on their posts in Discover.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, height: 1.5, color: Color(0xFF5F6368)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
