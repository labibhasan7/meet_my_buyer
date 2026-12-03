import 'package:flutter/material.dart';
import 'package:meet_my_app_buyer/widgets/round_back_icon.dart';

class AppTheme {
  // Golden Colors
  static const Color primaryGold = Color(0xFFFFD700);
  static const Color secondaryGold = Color(0xFFB8860B);
  
  // Prices (tiers, totals): deep gold text on a soft yellow surface.
  static const Color priceText = Color(0xFF6D5100);
  static const Color priceSurface = Color(0xFFFFF8DC);
  static const Color priceBorder = Color(0xFFF2E2A6);

  // Product page: warm grey cards, soft yellow for the highlighted tier.
  static const Color softSurface = Color(0xFFF5F3EF);
  static const Color tierHighlight = Color(0xFFF6D55C);

  /// Brand yellow, same as the seller app (#FADB2A).
  static const Color brand = Color(0xFFFADB2A);
  static const Color hairline = Color(0xFFE6E2DA);

  // Background Colors
  static const Color scaffoldBackground = Color(0xFFF5F6FA);
  static const Color cardColor = Colors.white;

  // Text Colors
  static const Color textPrimary = Color(0xFF1A1A2E);
  static const Color textSecondary = Colors.grey;

  static ThemeData get lightTheme {
    return ThemeData(
      primaryColor: primaryGold,
      scaffoldBackgroundColor: scaffoldBackground,
      cardColor: cardColor,
      colorScheme: const ColorScheme.light(
        primary: primaryGold,
        secondary: secondaryGold,
        surface: cardColor,
      ),
      appBarTheme: const AppBarTheme(
        // Theme yellow on every screen's top bar.
        backgroundColor: primaryGold,
        surfaceTintColor: primaryGold,
        elevation: 0,
        iconTheme: IconThemeData(color: textPrimary),
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
      ),
      // Every back button is the round "<" button.
      actionIconTheme: ActionIconThemeData(backButtonIconBuilder: (_) => const RoundBackIcon()),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Colors.white,
        selectedItemColor: secondaryGold,
        unselectedItemColor: Colors.grey,
        showUnselectedLabels: true,
        type: BottomNavigationBarType.fixed,
      ),
      iconTheme: const IconThemeData(
        color: textPrimary,
      ),
      textTheme: const TextTheme(
        bodyLarge: TextStyle(color: textPrimary),
        bodyMedium: TextStyle(color: textPrimary),
        titleLarge: TextStyle(color: textPrimary, fontWeight: FontWeight.bold),
      ),
    );
  }
}
