import 'package:flutter/material.dart';
import 'package:meet_my_app_buyer/providers/auth_provider.dart';
import 'package:meet_my_app_buyer/providers/order_provider.dart';
import 'package:meet_my_app_buyer/screens/auth/login_screen.dart';
import 'package:meet_my_app_buyer/theme/app_theme.dart';
import 'package:meet_my_app_buyer/widgets/order/order_card.dart';
import 'package:provider/provider.dart';

/// My Orders, inside the Profile tab. Needs login.
class OrderTab extends StatefulWidget {
  const OrderTab({super.key});

  @override
  State<OrderTab> createState() => _OrderTabState();
}

class _OrderTabState extends State<OrderTab> {
  OrderFilter _filter = OrderFilter.all;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<OrderProvider>().ensureLoaded();
    });
  }

  @override
  Widget build(BuildContext context) {
    final signedIn = context.watch<AuthProvider>().isSignedIn;
    if (!signedIn) return _LoginPrompt();

    final provider = context.watch<OrderProvider>();
    // The user may have just logged in on this tab.
    if (!provider.hasLoaded && !provider.isLoading && provider.error == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.read<OrderProvider>().ensureLoaded();
      });
    }
    final shown = provider.orders.where(_filter.matches).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final f in OrderFilter.values)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: _FilterPill(
                    label: f.label,
                    selected: _filter == f,
                    onTap: () => setState(() => _filter = f),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (!provider.hasLoaded && provider.isLoading)
          const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()))
        else if (shown.isEmpty && provider.error == null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: Text(
              provider.orders.isEmpty ? 'You have not placed any orders yet.' : 'No ${_filter.label.toLowerCase()} orders.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFF5F6368)),
            ),
          )
        else
          for (final o in shown) OrderCard(key: ValueKey(o.id), order: o),
        if (provider.error != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              children: [
                Text(provider.error!, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF5F6368))),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: provider.hasLoaded ? provider.loadMore : provider.refresh,
                  child: const Text('Try again'),
                ),
              ],
            ),
          )
        else if (provider.hasLoaded && provider.hasMore)
          Center(
            child: provider.isLoading
                ? const Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator())
                : TextButton(
                    onPressed: provider.loadMore,
                    style: TextButton.styleFrom(foregroundColor: AppTheme.secondaryGold),
                    child: const Text('Load more orders', style: TextStyle(fontWeight: FontWeight.w600)),
                  ),
          ),
      ],
    );
  }
}

class _LoginPrompt extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          const Text('Log in to see your orders.', style: TextStyle(color: Color(0xFF5F6368))),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => requireLogin(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryGold,
              foregroundColor: AppTheme.textPrimary,
              elevation: 0,
            ),
            child: const Text('Log in', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}

/// Status filter: black pill when selected, white with a border otherwise.
class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _FilterPill({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppTheme.textPrimary : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: selected ? AppTheme.textPrimary : AppTheme.hairline),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              color: selected ? Colors.white : AppTheme.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
