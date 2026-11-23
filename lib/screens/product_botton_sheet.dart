import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:meet_my_app_buyer/core/format.dart';
import 'package:meet_my_app_buyer/models/product.dart';
import 'package:meet_my_app_buyer/theme/app_theme.dart';
import 'package:meet_my_app_buyer/widgets/catalog/network_image_box.dart';

/// What the buyer picked in the order sheet.
class ProductOrderChoice {
  final ProductVariant? variant;
  final int quantity;
  const ProductOrderChoice({required this.variant, required this.quantity});
}

/// Lets the buyer choose a variation (if any) and a quantity (at least the
/// MOQ). Returns null if dismissed.
Future<ProductOrderChoice?> showProductOrderSheet(
  BuildContext context, {
  required ProductDetail product,
  required String confirmLabel,
}) {
  return showModalBottomSheet<ProductOrderChoice>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
    builder: (_) => _ProductOrderSheet(product: product, confirmLabel: confirmLabel),
  );
}

class _ProductOrderSheet extends StatefulWidget {
  final ProductDetail product;
  final String confirmLabel;
  const _ProductOrderSheet({required this.product, required this.confirmLabel});

  @override
  State<_ProductOrderSheet> createState() => _ProductOrderSheetState();
}

class _ProductOrderSheetState extends State<_ProductOrderSheet> {
  late final TextEditingController _qtyCtrl;
  final Map<String, String> _selection = {};
  late int _quantity;

  ProductDetail get product => widget.product;
  int get _moq => product.summary.moq;

  @override
  void initState() {
    super.initState();
    _quantity = _moq;
    _qtyCtrl = TextEditingController(text: '$_quantity');
    final initial = product.defaultVariant;
    if (initial != null) _selection.addAll(initial.attributes);
  }

  @override
  void dispose() {
    _qtyCtrl.dispose();
    super.dispose();
  }

  ProductVariant? get _variant => product.hasVariants ? product.variantMatching(_selection) : null;

  void _select(String type, String value) {
    setState(() {
      _selection[type] = value;
      if (product.variantMatching(_selection) == null) {
        // Jump to an existing combination that has this value.
        final match = product.variants.where((v) => v.attributes[type] == value).firstOrNull;
        if (match != null) {
          _selection
            ..clear()
            ..addAll(match.attributes);
        }
      }
    });
  }

  void _setQuantity(int q, {bool updateField = true}) {
    setState(() => _quantity = q);
    if (updateField) {
      _qtyCtrl.text = '$q';
      _qtyCtrl.selection = TextSelection.collapsed(offset: _qtyCtrl.text.length);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = product.summary;
    final variant = _variant;
    final unitPrice = product.unitPrice(variant: variant, quantity: _quantity);
    final validQty = _quantity >= _moq;
    final canConfirm = validQty && unitPrice != null && (!product.hasVariants || variant != null);
    final image = variant?.imageUrl ?? p.imageUrl;

    // Next tier the buyer could reach, as a hint.
    PriceTier? nextTier;
    if (!product.hasVariants) {
      nextTier = p.priceTiers.where((t) => t.minQty > _quantity).firstOrNull;
    }

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(color: const Color(0xFFDADCE0), borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(width: 72, height: 72, child: NetworkImageBox(url: image)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.name, maxLines: 2, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Text(
                        unitPrice == null
                            ? 'Choose an option'
                            : '${formatMoney(p.currency, unitPrice)} / ${shortUnit(p.unit)}',
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                      ),
                      if (variant?.stock != null)
                        Text('${formatQuantity(variant!.stock!, p.unit)} in stock',
                            style: const TextStyle(fontSize: 12, color: Color(0xFF5F6368))),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 16),
            for (final type in product.variationTypes) ...[
              Text(type, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final value in product.optionsFor(type))
                    ChoiceChip(
                      label: Text(value),
                      selected: _selection[type] == value,
                      onSelected: (_) => _select(type, value),
                      showCheckmark: false,
                      selectedColor: const Color(0xFFFFF4C2),
                      side: BorderSide(
                        color: _selection[type] == value ? AppTheme.secondaryGold : const Color(0xFFDADCE0),
                      ),
                      backgroundColor: Colors.white,
                    ),
                ],
              ),
              const SizedBox(height: 16),
            ],
            if (product.hasVariants && variant == null)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: Text('This combination is not available.', style: TextStyle(color: Color(0xFFB3261E))),
              ),
            Row(
              children: [
                const Expanded(
                  child: Text('Quantity', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                ),
                _StepButton(
                  icon: Icons.remove,
                  onTap: _quantity > _moq ? () => _setQuantity(_quantity - 1) : null,
                ),
                SizedBox(
                  width: 84,
                  child: TextField(
                    controller: _qtyCtrl,
                    textAlign: TextAlign.center,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(7)],
                    decoration: const InputDecoration(
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(vertical: 10),
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (v) => _setQuantity(int.tryParse(v) ?? 0, updateField: false),
                  ),
                ),
                _StepButton(icon: Icons.add, onTap: () => _setQuantity(_quantity + 1)),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              validQty
                  ? 'Minimum order ${formatQuantity(_moq, p.unit)}'
                  : 'Minimum order is ${formatQuantity(_moq, p.unit)}',
              style: TextStyle(fontSize: 12.5, color: validQty ? const Color(0xFF5F6368) : const Color(0xFFB3261E)),
            ),
            if (nextTier != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Order ${formatQuantity(nextTier.minQty, p.unit)} or more for '
                  '${formatMoney(p.currency, nextTier.price)} each',
                  style: const TextStyle(fontSize: 12.5, color: Color(0xFF5F6368)),
                ),
              ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Expanded(child: Text('Total', style: TextStyle(fontSize: 14, color: Color(0xFF5F6368)))),
                Text(
                  unitPrice == null || !validQty ? '-' : formatMoney(p.currency, unitPrice * _quantity),
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'Delivery charge is set by the seller when they accept your order.',
              style: TextStyle(fontSize: 12, color: Color(0xFF80868B)),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: canConfirm
                    ? () => Navigator.of(context).pop(ProductOrderChoice(variant: variant, quantity: _quantity))
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryGold,
                  foregroundColor: AppTheme.textPrimary,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: Text(widget.confirmLabel, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  const _StepButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onTap,
      icon: Icon(icon, size: 20),
      style: IconButton.styleFrom(
        side: const BorderSide(color: Color(0xFFDADCE0)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }
}
