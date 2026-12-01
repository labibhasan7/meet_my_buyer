import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:meet_my_app_buyer/core/format.dart';
import 'package:meet_my_app_buyer/models/cart_item_model.dart';
import 'package:meet_my_app_buyer/providers/cart_provider.dart';
import 'package:meet_my_app_buyer/theme/app_theme.dart';
import 'package:meet_my_app_buyer/widgets/cart/cart_check.dart';
import 'package:meet_my_app_buyer/widgets/catalog/network_image_box.dart';
import 'package:provider/provider.dart';

/// One cart line: check, photo, name, variation, unit price, quantity
/// stepper and line total.
class CartItemCard extends StatelessWidget {
  final String supplierId;
  final CartItem item;

  /// Prices for the seller's selected lines; variations count together.
  final CartPricing pricing;

  const CartItemCard({super.key, required this.supplierId, required this.item, required this.pricing});

  static const Color _muted = Color(0xFF6B665E);

  Future<void> _editQuantity(BuildContext context) async {
    final ctrl = TextEditingController(text: '${item.quantity}');
    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Quantity'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(7)],
          decoration: InputDecoration(
            helperText: 'Minimum ${formatQuantity(item.moq, item.unit)} for all variations together',
          ),
          onSubmitted: (v) => Navigator.of(ctx).pop(int.tryParse(v)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.of(ctx).pop(int.tryParse(ctrl.text)), child: const Text('Save')),
        ],
      ),
    );
    ctrl.dispose();
    if (result != null && result > 0 && context.mounted) {
      context.read<CartProvider>().setQuantity(item, result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.read<CartProvider>();
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 14, 12, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 22),
            child: CartCheck(
              value: item.isSelected,
              label: 'Select ${item.name}',
              onChanged: (v) => cart.setItemSelected(item, v),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              color: AppTheme.softSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.hairline),
            ),
            clipBehavior: Clip.antiAlias,
            child: NetworkImageBox(url: item.imageUrl),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        item.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                      ),
                    ),
                    Tooltip(
                      message: 'Remove',
                      child: InkWell(
                        onTap: () => cart.removeItem(supplierId, item.id),
                        customBorder: const CircleBorder(),
                        child: const Padding(
                          padding: EdgeInsets.all(2),
                          child: Icon(Icons.close, size: 20, color: _muted),
                        ),
                      ),
                    ),
                  ],
                ),
                if (item.variantLabel != null && item.variantLabel!.isNotEmpty)
                  Text(item.variantLabel!, style: const TextStyle(fontSize: 13, color: _muted)),
                Text(
                  '${formatMoney(item.currency, pricing.unitPrice(item))} / ${shortUnit(item.unit)}',
                  style: const TextStyle(fontSize: 13, color: _muted),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(color: AppTheme.softSurface, borderRadius: BorderRadius.circular(12)),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _StepButton(
                            icon: Icons.remove,
                            tooltip: 'Fewer',
                            filled: false,
                            // Each variation can go down to 1; the minimum is for the product.
                            onTap: item.quantity > 1 ? () => cart.setQuantity(item, item.quantity - 1) : null,
                          ),
                          InkWell(
                            onTap: () => _editQuantity(context),
                            child: Container(
                              constraints: const BoxConstraints(minWidth: 44),
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                              alignment: Alignment.center,
                              child: Text('${item.quantity}',
                                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                            ),
                          ),
                          _StepButton(
                            icon: Icons.add,
                            tooltip: 'More',
                            filled: true,
                            onTap: () => cart.setQuantity(item, item.quantity + 1),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          formatMoney(item.currency, pricing.subtotal(item)),
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: AppTheme.textPrimary),
                        ),
                      ),
                    ),
                  ],
                ),
                if (!pricing.meetsMoq(item))
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      item.variantId == null
                          ? 'Minimum order is ${formatQuantity(item.moq, item.unit)}'
                          : 'Minimum order is ${formatQuantity(item.moq, item.unit)} for all variations together '
                              '(${formatQuantity(pricing.productQuantity(item), item.unit)} now)',
                      style: const TextStyle(fontSize: 12, color: Color(0xFFB3261E)),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final bool filled;
  final VoidCallback? onTap;
  const _StepButton({required this.icon, required this.tooltip, required this.filled, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final disabled = onTap == null;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: filled ? Colors.white : Colors.transparent,
        borderRadius: BorderRadius.circular(9),
        child: InkWell(
          borderRadius: BorderRadius.circular(9),
          onTap: onTap,
          child: SizedBox(
            width: 34,
            height: 34,
            child: Icon(
              icon,
              size: 18,
              color: disabled ? const Color(0xFFBDB6AA) : (filled ? AppTheme.textPrimary : const Color(0xFF6B665E)),
            ),
          ),
        ),
      ),
    );
  }
}
