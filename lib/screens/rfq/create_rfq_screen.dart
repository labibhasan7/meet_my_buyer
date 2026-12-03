import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:meet_my_app_buyer/models/product.dart' show Category;
import 'package:meet_my_app_buyer/models/rfq.dart';
import 'package:meet_my_app_buyer/providers/auth_provider.dart';
import 'package:meet_my_app_buyer/services/catalog_service.dart';
import 'package:meet_my_app_buyer/services/rfq_service.dart';
import 'package:meet_my_app_buyer/theme/app_theme.dart';
import 'package:provider/provider.dart';

/// Post an RFQ: category, product name, photo, quantity and target price
/// per piece. Pops with the created [Rfq].
class CreateRfqScreen extends StatefulWidget {
  const CreateRfqScreen({super.key});

  @override
  State<CreateRfqScreen> createState() => _CreateRfqScreenState();
}

class _CreateRfqScreenState extends State<CreateRfqScreen> {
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
  String? _error;
  bool _photoMissing = false;

  @override
  void initState() {
    super.initState();
    _qtyCtrl.addListener(_refresh);
    _priceCtrl.addListener(_refresh);
  }

  void _refresh() => setState(() {});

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

  InputDecoration _decoration(String label, {String? hint, String? prefix, String? suffix}) {
    OutlineInputBorder border(Color c) =>
        OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: c));
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixText: prefix,
      suffixText: suffix,
      filled: true,
      fillColor: const Color(0xFFF8F9FA),
      border: border(const Color(0xFFDADCE0)),
      enabledBorder: border(const Color(0xFFDADCE0)),
      focusedBorder: border(AppTheme.secondaryGold),
    );
  }

  @override
  Widget build(BuildContext context) {
    final qty = int.tryParse(_qtyCtrl.text.trim());
    final price = double.tryParse(_priceCtrl.text.trim());
    final total = qty != null && price != null ? qty * price : null;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: AppTheme.brand,
        title: const Text('Request a quote', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                children: [
                  const Text(
                    'Tell sellers what you need. Sellers of this category will see your request and message you with an offer.',
                    style: TextStyle(fontSize: 13.5, height: 1.45, color: Color(0xFF5F6368)),
                  ),
                  const SizedBox(height: 18),
                  if (_error != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFDECEA),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFF5C2BE)),
                      ),
                      child: Text(_error!, style: const TextStyle(color: Color(0xFFB3261E), fontSize: 13)),
                    ),
                  FutureBuilder<List<Category>>(
                    future: _categories,
                    builder: (context, snap) {
                      final names = (snap.data ?? const <Category>[]).map((c) => c.name).toList();
                      return DropdownButtonFormField<String>(
                        initialValue: _category,
                        isExpanded: true,
                        decoration: _decoration(
                          'Category',
                          hint: snap.connectionState == ConnectionState.waiting ? 'Loading…' : 'Choose a category',
                        ),
                        items: [for (final n in names) DropdownMenuItem(value: n, child: Text(n))],
                        onChanged: _submitting ? null : (v) => setState(() => _category = v),
                        validator: (v) => v == null ? 'Choose a category' : null,
                      );
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _nameCtrl,
                    enabled: !_submitting,
                    maxLength: 200,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: _decoration('Product name', hint: 'e.g. Cotton T-shirt, round neck'),
                    validator: (v) => (v ?? '').trim().isEmpty ? 'Enter the product name' : null,
                  ),
                  const SizedBox(height: 6),
                  const Text('Product image', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  const SizedBox(height: 8),
                  _PhotoBox(bytes: _photoBytes, missing: _photoMissing, onTap: _submitting ? null : _pickPhoto),
                  const SizedBox(height: 18),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _qtyCtrl,
                          enabled: !_submitting,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          decoration: _decoration('Product amount', hint: 'e.g. 500', suffix: 'pcs'),
                          validator: (v) {
                            final n = int.tryParse((v ?? '').trim());
                            if (n == null || n <= 0) return 'Enter how many';
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _priceCtrl,
                          enabled: !_submitting,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                          decoration: _decoration('Target price', hint: 'per piece', prefix: '৳ '),
                          validator: (v) {
                            final n = double.tryParse((v ?? '').trim());
                            if (n == null || n <= 0) return 'Enter a price';
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                  if (total != null && total > 0) ...[
                    const SizedBox(height: 10),
                    Text(
                      'Target total: ৳ ${_money(total)}',
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppTheme.priceText),
                    ),
                  ],
                  const SizedBox(height: 24),
                  SizedBox(
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _submitting ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.brand,
                        foregroundColor: AppTheme.textPrimary,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      child: _submitting
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Text('Post RFQ', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String _money(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

class _PhotoBox extends StatelessWidget {
  final Uint8List? bytes;
  final bool missing;
  final VoidCallback? onTap;
  const _PhotoBox({required this.bytes, required this.missing, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            height: 150,
            width: double.infinity,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: const Color(0xFFF8F9FA),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: missing ? const Color(0xFFB3261E) : const Color(0xFFDADCE0)),
            ),
            child: bytes == null
                ? const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add_photo_alternate_outlined, size: 32, color: Color(0xFF5F6368)),
                      SizedBox(height: 6),
                      Text('Add a photo of the product', style: TextStyle(color: Color(0xFF5F6368))),
                    ],
                  )
                : Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.memory(bytes!, fit: BoxFit.cover),
                      const Positioned(
                        right: 8,
                        bottom: 8,
                        child: Chip(
                          avatar: Icon(Icons.edit, size: 16),
                          label: Text('Change'),
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                    ],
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
