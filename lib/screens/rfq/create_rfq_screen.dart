import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:meet_my_app_buyer/models/product.dart' show Category;
import 'package:meet_my_app_buyer/models/rfq.dart';
import 'package:meet_my_app_buyer/providers/auth_provider.dart';
import 'package:meet_my_app_buyer/services/catalog_service.dart';
import 'package:meet_my_app_buyer/services/rfq_service.dart';
import 'package:meet_my_app_buyer/theme/app_theme.dart';
import 'package:provider/provider.dart';

// Palette for the RFQ screens.
const Color kRfqBg = Color(0xFFFAF7EF);
const Color kRfqInk = Color(0xFF3A2E06);
const Color kRfqSub = Color(0xFF6E6350);
const Color kRfqBorder = Color(0xFFEDE6D6);
const Color kRfqYellow = AppTheme.brand;
const Color kRfqYellowSoft = Color(0xFFFEF9E3);
const Color kRfqYellowLine = Color(0xFFE9CF62);

/// Post an RFQ: category, product name, photo, quantity and target price
/// per piece. Pops with the created [Rfq].
class CreateRfqScreen extends StatefulWidget {
  const CreateRfqScreen({super.key});

  @override
  State<CreateRfqScreen> createState() => _CreateRfqScreenState();
}

class _CreateRfqScreenState extends State<CreateRfqScreen> {
  static const int _maxName = 200;

  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _service = RfqService();
  late final Future<List<Category>> _categories = CatalogService().listCategories(includeEmpty: true);

  String? _category;
  XFile? _photo;
  Uint8List? _photoBytes;
  bool _submitting = false;
  bool _photoMissing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nameCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _qtyCtrl.dispose();
    _priceCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final photo = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1600, imageQuality: 85);
    if (photo == null) return;
    final bytes = await photo.readAsBytes();
    if (!mounted) return;
    setState(() {
      _photo = photo;
      _photoBytes = bytes;
      _photoMissing = false;
    });
  }

  Future<void> _submit() async {
    setState(() => _error = null);
    final formOk = _formKey.currentState!.validate();
    setState(() => _photoMissing = _photo == null);
    if (!formOk || _photo == null) return;
    FocusScope.of(context).unfocus();
    setState(() => _submitting = true);
    final buyerName = context.read<AuthProvider>().buyerDetails.name;
    try {
      final url = await _service.uploadPhoto(_photo!);
      final rfq = await _service.create(
        category: _category!,
        productName: _nameCtrl.text.trim(),
        imageUrl: url,
        quantity: int.parse(_qtyCtrl.text.trim()),
        targetPrice: double.parse(_priceCtrl.text.trim()),
        buyerName: buyerName,
      );
      if (mounted) Navigator.of(context).pop<Rfq>(rfq);
    } catch (e) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _error = e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kRfqBg,
      appBar: AppBar(
        backgroundColor: kRfqYellow,
        surfaceTintColor: Colors.transparent,
        foregroundColor: kRfqInk,
        titleSpacing: 4,
        title: const Text('Request a quote', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 19)),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              children: [
                Expanded(
                  child: Form(
                    key: _formKey,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                      children: [
                        const Text(
                          "Tell sellers what you need. They'll message you with an offer.",
                          style: TextStyle(fontSize: 14, height: 1.45, color: kRfqSub),
                        ),
                        const SizedBox(height: 20),
                        if (_error != null) _ErrorBox(_error!),
                        const _Label('Category'),
                        FutureBuilder<List<Category>>(
                          future: _categories,
                          builder: (context, snap) {
                            final names = (snap.data ?? const <Category>[]).map((c) => c.name).toList();
                            return DropdownButtonFormField<String>(
                              initialValue: _category,
                              isExpanded: true,
                              icon: const Icon(Icons.keyboard_arrow_down_rounded, color: kRfqInk),
                              borderRadius: BorderRadius.circular(12),
                              dropdownColor: Colors.white,
                              style: const TextStyle(fontSize: 15, color: kRfqInk),
                              decoration: rfqInput(
                                snap.connectionState == ConnectionState.waiting ? 'Loading…' : 'Choose a category',
                                hintDark: true,
                              ),
                              items: [for (final n in names) DropdownMenuItem(value: n, child: Text(n))],
                              onChanged: _submitting ? null : (v) => setState(() => _category = v),
                              validator: (v) => v == null ? 'Choose a category' : null,
                            );
                          },
                        ),
                        const SizedBox(height: 18),
                        _Label('Product name', trailing: '${_nameCtrl.text.length}/$_maxName'),
                        TextFormField(
                          controller: _nameCtrl,
                          enabled: !_submitting,
                          textCapitalization: TextCapitalization.sentences,
                          inputFormatters: [LengthLimitingTextInputFormatter(_maxName)],
                          style: const TextStyle(fontSize: 15, color: kRfqInk),
                          decoration: rfqInput('e.g. Wireless earbuds'),
                          validator: (v) => (v ?? '').trim().isEmpty ? 'Enter the product name' : null,
                        ),
                        const SizedBox(height: 18),
                        const _Label('Product photo'),
                        _PhotoBox(bytes: _photoBytes, missing: _photoMissing, onTap: _submitting ? null : _pickPhoto),
                        const SizedBox(height: 18),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const _Label('Quantity'),
                                  TextFormField(
                                    controller: _qtyCtrl,
                                    enabled: !_submitting,
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                    style: const TextStyle(fontSize: 15, color: kRfqInk),
                                    decoration: rfqInput('e.g. 500'),
                                    validator: (v) {
                                      final n = int.tryParse((v ?? '').trim());
                                      return n == null || n <= 0 ? 'Enter how many' : null;
                                    },
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const _Label('Target price'),
                                  TextFormField(
                                    controller: _priceCtrl,
                                    enabled: !_submitting,
                                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                                    style: const TextStyle(fontSize: 15, color: kRfqInk),
                                    decoration: rfqInput('Per unit').copyWith(
                                      prefixIcon: const Padding(
                                        padding: EdgeInsets.only(left: 16, right: 8),
                                        child: Text('৳',
                                            style: TextStyle(
                                                fontSize: 16, fontWeight: FontWeight.w700, color: kRfqInk)),
                                      ),
                                      prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
                                    ),
                                    validator: (v) {
                                      final n = double.tryParse((v ?? '').trim());
                                      return n == null || n <= 0 ? 'Enter a price' : null;
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  child: RfqButton(
                    label: 'Post RFQ',
                    busy: _submitting,
                    onPressed: _submit,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// White rounded field with a soft beige border, as in the RFQ design.
InputDecoration rfqInput(String hint, {bool hintDark = false}) {
  OutlineInputBorder border(Color c, [double w = 1.2]) =>
      OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c, width: w));
  return InputDecoration(
    hintText: hint,
    hintStyle: TextStyle(fontSize: 15, color: hintDark ? kRfqInk : const Color(0xFF9A907C)),
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
    border: border(kRfqBorder),
    enabledBorder: border(kRfqBorder),
    disabledBorder: border(kRfqBorder),
    focusedBorder: border(kRfqYellowLine, 1.6),
    errorBorder: border(const Color(0xFFD93025)),
    focusedErrorBorder: border(const Color(0xFFD93025), 1.6),
  );
}

/// Big yellow (or white) rounded button used on the RFQ screens.
class RfqButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final bool primary;
  const RfqButton({super.key, required this.label, required this.onPressed, this.busy = false, this.primary = true});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: busy ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: primary ? kRfqYellow : Colors.white,
          disabledBackgroundColor: primary ? kRfqYellow.withValues(alpha: 0.6) : Colors.white,
          foregroundColor: kRfqInk,
          elevation: primary ? 2 : 0,
          shadowColor: kRfqYellow.withValues(alpha: 0.5),
          side: primary ? null : const BorderSide(color: kRfqBorder, width: 1.2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        child: busy
            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: kRfqInk))
            : Text(label, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  final String text;
  final String? trailing;
  const _Label(this.text, {this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(text, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: kRfqInk)),
          ),
          if (trailing != null) Text(trailing!, style: const TextStyle(fontSize: 13, color: kRfqSub)),
        ],
      ),
    );
  }
}

class _ErrorBox extends StatelessWidget {
  final String message;
  const _ErrorBox(this.message);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFDECEA),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFF5C2BE)),
      ),
      child: Text(message, style: const TextStyle(color: Color(0xFFB3261E), fontSize: 13.5)),
    );
  }
}

class _PhotoBox extends StatelessWidget {
  final Uint8List? bytes;
  final bool missing;
  final VoidCallback? onTap;
  const _PhotoBox({required this.bytes, required this.missing, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = missing ? const Color(0xFFD93025) : kRfqYellowLine;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: onTap,
          child: CustomPaint(
            foregroundPainter: bytes == null ? RfqDashedBorder(color: color, radius: 14) : null,
            child: Container(
              height: 170,
              width: double.infinity,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: kRfqYellowSoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: bytes == null
                  ? const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.photo_camera_outlined, size: 30, color: kRfqInk),
                        SizedBox(height: 10),
                        Text('Add a photo',
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: kRfqInk)),
                      ],
                    )
                  : Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.memory(bytes!, fit: BoxFit.cover),
                        Positioned(
                          right: 10,
                          bottom: 10,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.edit_outlined, size: 15, color: kRfqInk),
                                SizedBox(width: 4),
                                Text('Change',
                                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: kRfqInk)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
        if (missing)
          const Padding(
            padding: EdgeInsets.only(top: 6, left: 12),
            child: Text('Add a product photo', style: TextStyle(color: Color(0xFFB3261E), fontSize: 12)),
          ),
      ],
    );
  }
}

/// Dashed rounded-rectangle outline.
class RfqDashedBorder extends CustomPainter {
  final Color color;
  final double radius;
  const RfqDashedBorder({required this.color, this.radius = 12});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)).deflate(0.75));
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 9) {
        canvas.drawPath(metric.extractPath(d, d + 5), paint);
      }
    }
  }

  @override
  bool shouldRepaint(RfqDashedBorder old) => old.color != color || old.radius != radius;
}

String rfqMoney(num v) => NumberFormat('#,##0.##').format(v);
