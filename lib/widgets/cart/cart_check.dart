import 'package:flutter/material.dart';
import 'package:meet_my_app_buyer/theme/app_theme.dart';

/// Rounded square checkbox used in the cart (yellow when checked).
class CartCheck extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  final String label;

  const CartCheck({super.key, required this.value, required this.onChanged, required this.label});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      checked: value,
      label: label,
      child: InkWell(
        onTap: () => onChanged(!value),
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: value ? AppTheme.tierHighlight : Colors.white,
              borderRadius: BorderRadius.circular(7),
              border: Border.all(color: value ? AppTheme.tierHighlight : const Color(0xFFCFC9BE), width: 1.5),
            ),
            child: value ? const Icon(Icons.check, size: 16, color: AppTheme.textPrimary) : null,
          ),
        ),
      ),
    );
  }
}
