import 'package:flutter/material.dart';
import 'package:meet_my_app_buyer/theme/app_theme.dart';

/// A category as a square photo with its name underneath. Without a photo it
/// shows the category's first letter. [selected] adds a yellow border and check.
class CategoryTile extends StatelessWidget {
  final String name;
  final String? imageUrl;
  final VoidCallback onTap;
  final bool? selected;
  final double size;

  const CategoryTile({
    super.key,
    required this.name,
    required this.imageUrl,
    required this.onTap,
    this.selected,
    this.size = 68,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = selected == true;
    final fallback = Center(
      child: Text(
        name.isEmpty ? '?' : name[0].toUpperCase(),
        style: TextStyle(fontSize: size * 0.36, fontWeight: FontWeight.w800, color: AppTheme.priceText),
      ),
    );
    return Semantics(
      button: true,
      selected: selected,
      label: name,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          width: size + 8,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 120),
                    width: size,
                    height: size,
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: AppTheme.priceSurface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isSelected ? AppTheme.tierHighlight : AppTheme.hairline,
                        width: isSelected ? 2.5 : 1,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(13),
                      child: imageUrl == null
                          ? fallback
                          : Image.network(
                              imageUrl!,
                              fit: BoxFit.cover,
                              width: double.infinity,
                              height: double.infinity,
                              errorBuilder: (_, _, _) => fallback,
                            ),
                    ),
                  ),
                  if (isSelected)
                    Positioned(
                      right: -5,
                      bottom: -5,
                      child: Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: AppTheme.tierHighlight,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: const Icon(Icons.check, size: 13, color: AppTheme.textPrimary),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.2,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
