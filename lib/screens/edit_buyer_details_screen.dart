import 'package:flutter/material.dart';
import 'package:meet_my_app_buyer/models/buyer_details.dart';
import 'package:meet_my_app_buyer/providers/auth_provider.dart';
import 'package:meet_my_app_buyer/theme/app_theme.dart';
import 'package:meet_my_app_buyer/widgets/auth/login_required.dart';
import 'package:provider/provider.dart';

/// Edit the details used to prefill checkout (stored in the login account).
class EditBuyerDetailsScreen extends StatelessWidget {
  const EditBuyerDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const LoginRequired(
      title: 'Checkout details',
      message: 'Log in to edit your details.',
      child: _EditForm(),
    );
  }
}

class _EditForm extends StatefulWidget {
  const _EditForm();

  @override
  State<_EditForm> createState() => _EditFormState();
}

class _EditFormState extends State<_EditForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _company;
  late final TextEditingController _address;
  String? _error;

  @override
  void initState() {
    super.initState();
    final d = context.read<AuthProvider>().buyerDetails;
    _name = TextEditingController(text: d.name);
    _phone = TextEditingController(text: d.phone);
    _company = TextEditingController(text: d.company);
    _address = TextEditingController(text: d.address);
  }

  @override
  void dispose() {
    for (final c in [_name, _phone, _company, _address]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _error = null);
    final error = await context.read<AuthProvider>().saveBuyerDetails(BuyerDetails(
          name: _name.text,
          phone: _phone.text,
          company: _company.text,
          address: _address.text,
        ));
    if (!mounted) return;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.of(context).pop();
  }

  Widget _field(TextEditingController c, String label, int maxLength,
      {int maxLines = 1, TextInputType? keyboard, String? autofill}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: c,
        maxLength: maxLength,
        maxLines: maxLines,
        minLines: 1,
        keyboardType: maxLines > 1 ? TextInputType.multiline : keyboard,
        autofillHints: autofill == null ? null : [autofill],
        decoration: InputDecoration(
          labelText: label,
          counterText: '',
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<AuthProvider>().isBusy;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: AppTheme.primaryGold,
        surfaceTintColor: AppTheme.primaryGold,
        title: const Text('Checkout details', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Used to fill in checkout. You can still change them on each order.',
              style: TextStyle(fontSize: 13, color: Color(0xFF5F6368)),
            ),
            const SizedBox(height: 16),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(_error!, style: const TextStyle(color: Color(0xFFB3261E))),
              ),
            _field(_name, 'Full name', 120, autofill: AutofillHints.name),
            _field(_phone, 'Phone', 30, keyboard: TextInputType.phone, autofill: AutofillHints.telephoneNumber),
            _field(_company, 'Company (optional)', 120, autofill: AutofillHints.organizationName),
            _field(_address, 'Delivery address', 300, maxLines: 3, autofill: AutofillHints.fullStreetAddress),
            const SizedBox(height: 8),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: busy ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryGold,
                  foregroundColor: AppTheme.textPrimary,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: busy
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Save', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
