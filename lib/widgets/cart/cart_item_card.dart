import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:meet_my_app_buyer/core/format.dart';
import 'package:meet_my_app_buyer/models/cart_item_model.dart';
import 'package:meet_my_app_buyer/providers/cart_provider.dart';
import 'package:meet_my_app_buyer/theme/app_theme.dart';
import 'package:meet_my_app_buyer/widgets/catalog/network_image_box.dart';
import 'package:provider/provider.dart';

class CartItemCard extends StatelessWidget {
  final String supplierId;
  final CartItem item;

  const CartItemCard({super.key, required this.supplierId, required this.item});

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
          decoration: InputDecoration(helperText: 'Minimum ${formatQuantity(item.moq, item.unit)}'),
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
      padding: const EdgeInsets.fromLTRB(4, 8, 14, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Checkbox(
            value: item.isSelected,
            onChanged: (v) => cart.setItemSelected(item, v ?? false),
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(width: 72, height: 72, child: NetworkImageBox(url: item.imageUrl)),
          ),
          const SizedBox(width: 10),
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
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                      ),
                    ),
                    InkWell(
                      onTap: () => cart.removeItem(supplierId, item.id),
                      customBorder: const CircleBorder(),
                      child: const Padding(
                        padding: EdgeInsets.all(2),
                        child: Icon(Icons.close, size: 18, color: Color(0xFF80868B), semanticLabel: 'Remove'),
                      ),
                    ),
                  ],
                ),
                if (item.variantLabel != null && item.variantLabel!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(item.variantLabel!,
                        style: const TextStyle(fontSize: 12.5, color: Color(0xFF5F6368))),
                  ),
                const SizedBox(height: 4),
                Text(
                  '${formatMoney(item.currency, item.unitPrice)} / ${shortUnit(item.unit)}',
                  style: const TextStyle(fontSize: 13, color: Color(0xFF3C4043)),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _QtyButton(
                      icon: Icons.remove,
                      onTap: item.quantity > item.moq ? () => cart.setQuantity(item, item.quantity - 1) : null,
                    ),
                    InkWell(
                      onTap: () => _editQuantity(context),
                      child: Container(
                        constraints: const BoxConstraints(minWidth: 56),
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                        alignment: Alignment.center,
                        child: Text('${item.quantity}', style: const TextStyle(fontWeight: FontWeight.w600)),
                      ),
                    ),
                    _QtyButton(icon: Icons.add, onTap: () => cart.setQuantity(item, item.quantity + 1)),
                    const Spacer(),
                    Text(
                      formatMoney(item.currency, item.subtotal),
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: AppTheme.textPrimary),
                    ),
                  ],
                ),
                if (!item.meetsMoq)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      'Minimum order is ${formatQuantity(item.moq, item.unit)}',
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

class _QtyButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  const _QtyButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFFDADCE0)),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Icon(icon, size: 16, color: onTap == null ? const Color(0xFFBDC1C6) : AppTheme.textPrimary),
      ),
    );
  }
}
