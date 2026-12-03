import 'package:flutter/material.dart';

/// The app's back button look: a light round button with a "<" chevron.
/// Used for every back button (set in the theme's actionIconTheme).
class RoundBackIcon extends StatelessWidget {
  const RoundBackIcon({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: const BoxDecoration(color: Color(0xFFF5F3EF), shape: BoxShape.circle),
      child: const Icon(Icons.chevron_left, size: 26, color: Color(0xFF1A1A2E)),
    );
  }
}
