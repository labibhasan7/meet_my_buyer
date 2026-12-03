import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:meet_my_app_buyer/models/rfq.dart';
import 'package:meet_my_app_buyer/screens/auth/login_screen.dart';
import 'package:meet_my_app_buyer/screens/rfq/create_rfq_screen.dart';
import 'package:meet_my_app_buyer/screens/rfq/rfq_posted_screen.dart';
import 'package:meet_my_app_buyer/services/rfq_service.dart';
import 'package:meet_my_app_buyer/theme/app_theme.dart';

/// Logs in if needed, then opens the RFQ form, followed by the "Your request
/// is live" screen. Returns true if at least one RFQ was posted.
/// [fromMyRfqs]: already on My RFQs, so "View my requests" just goes back.
Future<bool> openCreateRfq(BuildContext context, {bool fromMyRfqs = false}) async {
  if (!await requireLogin(context, reason: 'Log in to request a quote.')) return false;
  if (!context.mounted) return false;
  final navigator = Navigator.of(context);
  var posted = false;
  while (true) {
    final rfq = await navigator.push<Rfq>(MaterialPageRoute(builder: (_) => const CreateRfqScreen()));
    if (rfq == null) return posted;
    posted = true;
    final action = await navigator.push<RfqPostedAction>(
      MaterialPageRoute(builder: (_) => RfqPostedScreen(rfq: rfq), fullscreenDialog: true),
    );
    if (action == RfqPostedAction.postAnother) continue;
    if (action == RfqPostedAction.viewRequests && !fromMyRfqs) {
      navigator.push(MaterialPageRoute(builder: (_) => const MyRfqsScreen()));
    }
    return posted;
  }
}

/// The buyer's RFQs: open ones can be closed once they found a seller.
class MyRfqsScreen extends StatefulWidget {
  const MyRfqsScreen({super.key});

  @override
  State<MyRfqsScreen> createState() => _MyRfqsScreenState();
}

class _MyRfqsScreenState extends State<MyRfqsScreen> {
  final _service = RfqService();
  List<Rfq>? _items;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final items = await _service.mine();
      if (mounted) {
        setState(() {
          _items = items;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  Future<void> _create() async {
    final posted = await openCreateRfq(context, fromMyRfqs: true);
    if (posted && mounted) _load();
  }

  Future<void> _close(Rfq rfq) async {
    try {
      final updated = await _service.close(rfq.id);
      if (mounted) setState(() => _items = [for (final r in _items!) r.id == rfq.id ? updated : r]);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _delete(Rfq rfq) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this RFQ?'),
        content: Text('"${rfq.productName}" will be removed for sellers too.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: const Color(0xFFB3261E)),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await _service.delete(rfq.id);
      if (mounted) setState(() => _items = _items!.where((r) => r.id != rfq.id).toList());
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    Widget body;
    if (items == null && _error == null) {
      body = const Center(child: CircularProgressIndicator());
    } else if (items == null) {
      body = _Message(
        icon: Icons.cloud_off_rounded,
        title: "Couldn't load your RFQs",
        text: _error!,
        action: TextButton(onPressed: _load, child: const Text('Try again')),
      );
    } else if (items.isEmpty) {
      body = _Message(
        icon: Icons.request_quote_outlined,
        title: 'No RFQs yet',
        text: 'Tell sellers what you want to buy and the price you hope to pay. They will message you with offers.',
        action: FilledButton(
          onPressed: _create,
          style: FilledButton.styleFrom(backgroundColor: AppTheme.brand, foregroundColor: AppTheme.textPrimary),
          child: const Text('Request a quote'),
        ),
      );
    } else {
      body = RefreshIndicator(
        onRefresh: _load,
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (_, i) => _RfqCard(
            rfq: items[i],
            onClose: () => _close(items[i]),
            onDelete: () => _delete(items[i]),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: AppTheme.brand,
        title: const Text('My RFQs', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: body,
      floatingActionButton: (items?.isNotEmpty ?? false)
          ? FloatingActionButton.extended(
              onPressed: _create,
              backgroundColor: AppTheme.brand,
              foregroundColor: AppTheme.textPrimary,
              icon: const Icon(Icons.add),
              label: const Text('New RFQ', style: TextStyle(fontWeight: FontWeight.w700)),
            )
          : null,
    );
  }
}

String _money(double v) => NumberFormat('#,##0.##').format(v);

class _RfqCard extends StatelessWidget {
  final Rfq rfq;
  final VoidCallback onClose;
  final VoidCallback onDelete;
  const _RfqCard({required this.rfq, required this.onClose, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.hairline),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 72,
              height: 72,
              child: rfq.imageUrl == null
                  ? const ColoredBox(color: AppTheme.softSurface, child: Icon(Icons.image_outlined))
                  : Image.network(rfq.imageUrl!, fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                          const ColoredBox(color: AppTheme.softSurface, child: Icon(Icons.image_outlined))),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(rfq.productName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                    ),
                    _StatusPill(open: rfq.isOpen),
                  ],
                ),
                const SizedBox(height: 2),
                Text(rfq.category, style: const TextStyle(fontSize: 12.5, color: Color(0xFF5F6368))),
                const SizedBox(height: 6),
                Text('${_money(rfq.quantity.toDouble())} pcs · target ৳ ${_money(rfq.targetPrice)} / pc',
                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppTheme.priceText)),
                if (rfq.createdAt != null)
                  Text('Posted ${DateFormat('d MMM yyyy').format(rfq.createdAt!)}',
                      style: const TextStyle(fontSize: 12, color: Color(0xFF80868B))),
              ],
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'More',
            onSelected: (v) => v == 'close' ? onClose() : onDelete(),
            itemBuilder: (_) => [
              if (rfq.isOpen) const PopupMenuItem(value: 'close', child: Text('Close (found a seller)')),
              const PopupMenuItem(value: 'delete', child: Text('Delete')),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final bool open;
  const _StatusPill({required this.open});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: open ? const Color(0xFFE6F4EA) : const Color(0xFFF1F3F4),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(open ? 'Open' : 'Closed',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: open ? const Color(0xFF1E6B4A) : const Color(0xFF5F6368),
          )),
    );
  }
}

class _Message extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;
  final Widget action;
  const _Message({required this.icon, required this.title, required this.text, required this.action});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: const Color(0xFF94A3B8)),
            const SizedBox(height: 12),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16.5)),
            const SizedBox(height: 6),
            Text(text, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF5F6368), height: 1.45)),
            const SizedBox(height: 14),
            action,
          ],
        ),
      ),
    );
  }
}
