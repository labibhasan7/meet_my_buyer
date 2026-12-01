import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:meet_my_app_buyer/core/format.dart';
import 'package:meet_my_app_buyer/models/product.dart';
import 'package:meet_my_app_buyer/theme/app_theme.dart';
import 'package:meet_my_app_buyer/widgets/catalog/network_image_box.dart';

/// One variation (or the product itself) and how many of it.
class ProductOrderLine {
  final ProductVariant? variant;
  final int quantity;
  const ProductOrderLine({required this.variant, required this.quantity});
}

/// What the buyer picked in the order sheet: one line per variation with a
/// quantity (or a single line for products without variations).
class ProductOrderChoice {
  final List<ProductOrderLine> lines;

  /// True for "Confirm order" (go to checkout), false for "Add to cart".
  final bool confirmOrder;

  const ProductOrderChoice({required this.lines, required this.confirmOrder});

  int get totalQuantity => lines.fold(0, (n, l) => n + l.quantity);
}

/// Lets the buyer choose quantities, with the wholesale price tiers. For a
/// product with variations the buyer can take several (e.g. 60 Red + 40
/// Blue); the minimum order and price tier use the combined quantity.
/// Returns null if dismissed.
Future<ProductOrderChoice?> showProductOrderSheet(BuildContext context, {required ProductDetail product}) {
  return showModalBottomSheet<ProductOrderChoice>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _ProductOrderSheet(product: product),
  );
}

class _ProductOrderSheet extends StatefulWidget {
  final ProductDetail product;
  const _ProductOrderSheet({required this.product});

  @override
  State<_ProductOrderSheet> createState() => _ProductOrderSheetState();
}

class _ProductOrderSheetState extends State<_ProductOrderSheet> {
  late final TextEditingController _qtyCtrl;
  late int _qty; // products without variations

  /// Quantity per variation id (products with variations).
  final Map<String, int> _variantQty = {};
  final Map<String, TextEditingController> _variantCtrls = {};

  ProductDetail get product => widget.product;
  Product get p => product.summary;
  int get _moq => p.moq;
  bool get _hasVariants => product.hasVariants;

  @override
  void initState() {
    super.initState();
    _qty = _moq;
    _qtyCtrl = TextEditingController(text: '$_qty');
    // Variations all start at 0: the buyer enters every quantity, and can
    // order once the total reaches the minimum.
  }

  @override
  void dispose() {
    _qtyCtrl.dispose();
    for (final c in _variantCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  bool _available(ProductVariant v) => v.stock == null || v.stock! > 0;

  int _qtyOf(ProductVariant v) => _variantQty[v.id] ?? 0;

  TextEditingController _ctrlFor(ProductVariant v) =>
      _variantCtrls.putIfAbsent(v.id, () => TextEditingController(text: '${_qtyOf(v)}'));

  void _setVariantQty(ProductVariant v, int q, {bool updateField = true}) {
    final value = q < 0 ? 0 : q;
    setState(() => _variantQty[v.id] = value);
    if (updateField) {
      final c = _ctrlFor(v);
      c.text = '$value';
      c.selection = TextSelection.collapsed(offset: c.text.length);
    }
  }

  /// Combined quantity: all variations together.
  int get _totalQty => _hasVariants ? _variantQty.values.fold(0, (n, q) => n + q) : _qty;

  List<ProductOrderLine> get _lines => _hasVariants
      ? [
          for (final v in product.variants)
            if (_qtyOf(v) > 0) ProductOrderLine(variant: v, quantity: _qtyOf(v)),
        ]
      : [ProductOrderLine(variant: null, quantity: _qty)];

  // ---- price ----------------------------------------------------------------

  /// The tier the combined quantity reaches.
  PriceTier? get _currentTier {
    final tiers = p.priceTiers;
    if (tiers.isEmpty) return null;
    PriceTier chosen = tiers.first;
    for (final t in tiers) {
      if (_totalQty >= t.minQty) chosen = t;
    }
    return chosen;
  }

  double? _unitPriceOf(ProductVariant? v) => product.unitPrice(variant: v, quantity: _totalQty);

  double get _total => _lines.fold(0, (sum, l) => sum + (_unitPriceOf(l.variant) ?? 0) * l.quantity);

  /// Saved compared with the first tier's price (tiered products only).
  double get _saved {
    final tier = _currentTier;
    if (tier == null) return 0;
    final diff = (p.priceTiers.first.price - tier.price) * _totalQty;
    return diff > 0 ? diff : 0;
  }

  void _setQty(int q, {bool updateField = true}) {
    setState(() => _qty = q);
    if (updateField) {
      _qtyCtrl.text = '$q';
      _qtyCtrl.selection = TextSelection.collapsed(offset: _qtyCtrl.text.length);
    }
  }

  bool get _meetsMoq => _totalQty >= _moq;

  bool get _hasPrice => _lines.every((l) => _unitPriceOf(l.variant) != null);

  /// Orders only when the combined quantity reaches the minimum; otherwise
  /// explains what's missing.
  Future<void> _finish(bool confirmOrder) async {
    if (!_meetsMoq || _lines.isEmpty) {
      final short = _moq - _totalQty;
      final together = _hasVariants ? ' for all variations together' : '';
      await showDialog<void>(
        context: context,
        builder: (_) => _MinimumOrderDialog(
          message: _totalQty == 0
              ? 'Minimum order is ${formatQuantity(_moq, p.unit)}$together. Enter the quantities you need.'
              : 'Minimum order is ${formatQuantity(_moq, p.unit)}$together. '
                  'You have ${formatQuantity(_totalQty, p.unit)}, add ${formatQuantity(short, p.unit)} more.',
          have: _totalQty,
          minimum: _moq,
          unit: p.unit,
        ),
      );
      return;
    }
    if (!_hasPrice) return;
    Navigator.of(context).pop(ProductOrderChoice(lines: _lines, confirmOrder: confirmOrder));
  }

  // ---- UI -------------------------------------------------------------------

  static const Color _muted = Color(0xFF6B665E);
  static const Color _ink = AppTheme.textPrimary;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: media.size.height * 0.9),
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(color: const Color(0xFFD9D5CD), borderRadius: BorderRadius.circular(2)),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildHeader(),
                      const SizedBox(height: 18),
                      _buildPriceCards(),
                      const SizedBox(height: 12),
                      _buildDeliveryNote(),
                      const SizedBox(height: 22),
                      if (_hasVariants) _buildVariantQuantities() else _buildQuantitySection(),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),
              _buildFooter(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final firstChosen = _lines.where((l) => l.variant?.imageUrl != null).firstOrNull;
    final image = firstChosen?.variant?.imageUrl ?? p.imageUrl;
    final seller = p.seller;
    return Row(
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(color: AppTheme.softSurface, borderRadius: BorderRadius.circular(12)),
          clipBehavior: Clip.antiAlias,
          child: NetworkImageBox(url: image),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                p.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: _ink),
              ),
              const SizedBox(height: 2),
              Text(
                seller == null
                    ? 'Seller'
                    : seller.isVerified
                        ? '${seller.displayName}  ·  Verified'
                        : seller.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, color: _muted),
              ),
            ],
          ),
        ),
        Tooltip(
          message: 'Close',
          child: Material(
            color: AppTheme.softSurface,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => Navigator.of(context).pop(),
              child: const SizedBox(width: 40, height: 40, child: Icon(Icons.close, size: 20, color: _ink)),
            ),
          ),
        ),
      ],
    );
  }

  /// One card per tier; the tier the current quantity reaches is yellow.
  Widget _buildPriceCards() {
    final tiers = p.priceTiers;
    final current = _currentTier;
    final cards = <(String, String, bool)>[
      if (tiers.isNotEmpty)
        for (var i = 0; i < tiers.length; i++)
          (formatMoney(p.currency, tiers[i].price), tierRangeLabel(tiers, i, p.unit), identical(tiers[i], current))
      else
        (
          _noTierPriceLabel,
          'per ${shortUnit(p.unit)}',
          true,
        ),
    ];

    Widget card((String, String, bool) c) => AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
          decoration: BoxDecoration(
            color: c.$3 ? AppTheme.tierHighlight : AppTheme.softSurface,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(c.$1, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: _ink)),
              ),
              const SizedBox(height: 3),
              Text(
                c.$2,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11.5, color: c.$3 ? const Color(0xFF4A3B00) : _muted),
              ),
            ],
          ),
        );

    if (cards.length <= 3) {
      return Row(
        children: [
          for (var i = 0; i < cards.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(child: card(cards[i])),
          ],
          if (cards.length == 1) const Spacer(),
        ],
      );
    }
    return SizedBox(
      height: 66,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: cards.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) => SizedBox(width: 112, child: card(cards[i])),
      ),
    );
  }

  Widget _buildDeliveryNote() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(color: AppTheme.priceSurface, borderRadius: BorderRadius.circular(12)),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, size: 16, color: AppTheme.priceText),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Delivery charge is set by the seller when they accept your order.',
              style: TextStyle(fontSize: 12.5, height: 1.4, color: Color(0xFF4A3B00)),
            ),
          ),
        ],
      ),
    );
  }

  /// Price shown when the product has no tiers: one price, or a range
  /// across variations.
  String get _noTierPriceLabel {
    if (!_hasVariants) {
      final price = _unitPriceOf(null);
      return price == null ? '-' : formatMoney(p.currency, price);
    }
    final prices = product.variants.map((v) => v.price).toSet().toList()..sort();
    if (prices.isEmpty) return '-';
    return prices.length == 1
        ? formatMoney(p.currency, prices.first)
        : '${formatMoney(p.currency, prices.first)} - ${formatMoney(p.currency, prices.last)}';
  }

  /// One quantity per variation. With two variation types (e.g. Color and
  /// Size) rows are grouped under the first one.
  Widget _buildVariantQuantities() {
    final total = _totalQty;
    final types = product.variationTypes;
    final groupType = types.length > 1 ? types.first : null;

    final rows = <Widget>[];
    if (groupType == null) {
      for (final v in product.variants) {
        rows.add(_variantRow(v, v.label(types), image: v.imageUrl ?? product.optionImage(types.first, v.attributes[types.first] ?? '')));
      }
    } else {
      final rest = types.skip(1).toList();
      for (final option in product.optionsFor(groupType)) {
        final inGroup = product.variants.where((v) => v.attributes[groupType] == option).toList();
        final groupQty = inGroup.fold<int>(0, (n, v) => n + _qtyOf(v));
        rows.add(Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 4),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(color: AppTheme.softSurface, borderRadius: BorderRadius.circular(8)),
                clipBehavior: Clip.antiAlias,
                child: NetworkImageBox(url: product.optionImage(groupType, option) ?? inGroup.first.imageUrl),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(option, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: _ink)),
              ),
              if (groupQty > 0)
                Text(formatQuantity(groupQty, p.unit), style: const TextStyle(fontSize: 12.5, color: _muted)),
            ],
          ),
        ));
        for (final v in inGroup) {
          rows.add(_variantRow(v, v.label(rest), indent: true));
        }
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            const Expanded(
              child: Text('Choose quantities', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: _ink)),
            ),
            Text.rich(
              TextSpan(
                text: 'Total ',
                style: const TextStyle(fontSize: 13, color: _muted),
                children: [
                  TextSpan(
                    text: formatQuantity(total, p.unit),
                    style: const TextStyle(fontWeight: FontWeight.w800, color: _ink),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ...rows,
      ],
    );
  }

  Widget _variantRow(ProductVariant v, String label, {String? image, bool indent = false}) {
    final qty = _qtyOf(v);
    final available = _available(v);
    final ctrl = _ctrlFor(v);
    return Opacity(
      opacity: available ? 1 : 0.4,
      child: Padding(
        padding: EdgeInsets.only(left: indent ? 46 : 0, top: 6, bottom: 6),
        child: Row(
          children: [
            if (!indent) ...[
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppTheme.softSurface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: qty > 0 ? _ink : AppTheme.hairline, width: qty > 0 ? 1.5 : 1),
                ),
                clipBehavior: Clip.antiAlias,
                child: NetworkImageBox(url: image),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: Text(
                available ? (label.isEmpty ? '-' : label) : '$label  (out of stock)',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: qty > 0 ? FontWeight.w800 : FontWeight.w500,
                  color: _ink,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(color: AppTheme.softSurface, borderRadius: BorderRadius.circular(12)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _stepButton(
                    icon: Icons.remove,
                    tooltip: 'Fewer $label',
                    filled: false,
                    onTap: available && qty > 0 ? () => _setVariantQty(v, qty - 1) : null,
                  ),
                  SizedBox(
                    width: 52,
                    child: TextField(
                      controller: ctrl,
                      enabled: available,
                      textAlign: TextAlign.center,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(7)],
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: _ink),
                      decoration: const InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(vertical: 8),
                      ),
                      onChanged: (t) => _setVariantQty(v, int.tryParse(t) ?? 0, updateField: false),
                    ),
                  ),
                  _stepButton(
                    icon: Icons.add,
                    tooltip: 'More $label',
                    filled: true,
                    onTap: available ? () => _setVariantQty(v, qty + 1) : null,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuantitySection() {
    final stock = product.stock;
    final validQty = _qty >= _moq;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text('Quantity', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: _ink)),
            ),
            if (stock != null)
              Text(
                stock > 0 ? 'Stock: ${formatQuantity(stock, p.unit)}' : 'Out of stock',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: stock > 0 ? const Color(0xFF2E7D32) : const Color(0xFFB3261E),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(color: AppTheme.softSurface, borderRadius: BorderRadius.circular(14)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _stepButton(
                    icon: Icons.remove,
                    tooltip: 'Fewer',
                    filled: false,
                    onTap: _qty > _moq ? () => _setQty(_qty - 1) : null,
                  ),
                  SizedBox(
                    width: 64,
                    child: TextField(
                      controller: _qtyCtrl,
                      textAlign: TextAlign.center,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(7)],
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: _ink),
                      decoration: const InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(vertical: 8),
                      ),
                      onChanged: (v) => _setQty(int.tryParse(v) ?? 0, updateField: false),
                    ),
                  ),
                  _stepButton(icon: Icons.add, tooltip: 'More', filled: true, onTap: () => _setQty(_qty + 1)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text.rich(
                TextSpan(
                  text: 'Minimum order: ',
                  style: TextStyle(fontSize: 13, color: validQty ? _muted : const Color(0xFFB3261E)),
                  children: [
                    TextSpan(
                      text: formatQuantity(_moq, p.unit),
                      style: TextStyle(fontWeight: FontWeight.w800, color: validQty ? _ink : const Color(0xFFB3261E)),
                    ),
                  ],
                ),
                textAlign: TextAlign.right,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _stepButton({required IconData icon, required String tooltip, required bool filled, required VoidCallback? onTap}) {
    final disabled = onTap == null;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: filled ? Colors.white : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(icon, size: 20, color: disabled ? const Color(0xFFBDB6AA) : (filled ? _ink : _muted)),
          ),
        ),
      ),
    );
  }

  Widget _buildFooter() {
    // The price always reflects what's entered; the buttons explain the
    // minimum when it isn't reached yet.
    final hasQty = _totalQty > 0 && _hasPrice;
    return Container(
      padding: EdgeInsets.fromLTRB(18, 14, 18, 14 + MediaQuery.of(context).padding.bottom),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppTheme.hairline)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    hasQty ? formatMoney(p.currency, _total) : formatMoney(p.currency, 0),
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: _ink),
                  ),
                ),
                if (hasQty && _saved > 0)
                  Text(
                    'You save ${formatMoney(p.currency, _saved)}',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF2E7D32)),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: () => _finish(false),
            style: OutlinedButton.styleFrom(
              foregroundColor: _ink,
              backgroundColor: Colors.white,
              side: const BorderSide(color: AppTheme.hairline, width: 1.5),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            child: const Text('Add to Cart', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: () => _finish(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.tierHighlight,
              foregroundColor: _ink,
              disabledBackgroundColor: const Color(0xFFE6E2DA),
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            child: const Text('Confirm Order', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }
}

/// "Minimum order not reached": the message, a progress bar towards the
/// minimum ("7 of 10 pcs" · "3 more needed") and an OK button.
class _MinimumOrderDialog extends StatelessWidget {
  final String message;
  final int have;
  final int minimum;
  final String? unit;

  const _MinimumOrderDialog({required this.message, required this.have, required this.minimum, this.unit});

  static const Color _ink = AppTheme.textPrimary;
  static const Color _muted = Color(0xFF6B665E);

  @override
  Widget build(BuildContext context) {
    final progress = minimum <= 0 ? 1.0 : (have / minimum).clamp(0.0, 1.0);
    final short = minimum - have;
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Minimum order not reached',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: _ink),
            ),
            const SizedBox(height: 10),
            Text(message, style: const TextStyle(fontSize: 14.5, height: 1.45, color: _muted)),
            const SizedBox(height: 18),
            Semantics(
              label: '$have of $minimum',
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  backgroundColor: AppTheme.softSurface,
                  valueColor: const AlwaysStoppedAnimation(AppTheme.tierHighlight),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      style: const TextStyle(fontSize: 13, color: _muted),
                      children: [
                        TextSpan(text: '$have', style: const TextStyle(fontWeight: FontWeight.w800, color: _ink)),
                        TextSpan(text: ' of ${formatQuantity(minimum, unit)}'),
                      ],
                    ),
                  ),
                ),
                if (short > 0)
                  Text('$short more needed', style: const TextStyle(fontSize: 13, color: _muted)),
              ],
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.tierHighlight,
                  foregroundColor: _ink,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: const Text('OK', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
