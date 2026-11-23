import 'package:flutter/material.dart';
import 'package:meet_my_app_buyer/models/buyer_details.dart';
import 'package:meet_my_app_buyer/providers/auth_provider.dart';
import 'package:meet_my_app_buyer/providers/order_provider.dart';
import 'package:meet_my_app_buyer/screens/auth/login_screen.dart';
import 'package:meet_my_app_buyer/screens/edit_buyer_details_screen.dart';
import 'package:meet_my_app_buyer/theme/app_theme.dart';
import 'package:meet_my_app_buyer/widgets/catalog/cart_button.dart';
import 'package:meet_my_app_buyer/widgets/profile/order_tab.dart';
import 'package:meet_my_app_buyer/widgets/profile/wishlist_tab.dart';
import 'package:provider/provider.dart';

/// Account (email, saved checkout details, log out), My Orders and Wishlist.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  static const int ordersSection = 0;
  static const int wishlistSection = 1;

  /// The selected section. Other screens set it to jump here.
  static final ValueNotifier<int> selectedSection = ValueNotifier(ordersSection);

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  int get _section => ProfileScreen.selectedSection.value;

  void _onSectionChanged() => setState(() {});

  @override
  void initState() {
    super.initState();
    ProfileScreen.selectedSection.addListener(_onSectionChanged);
  }

  @override
  void dispose() {
    ProfileScreen.selectedSection.removeListener(_onSectionChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: const Text('Profile', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        actions: const [CartButton(), SizedBox(width: 4)],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          if (_section == ProfileScreen.ordersSection) await context.read<OrderProvider>().refresh();
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            const _AccountCard(),
            const SizedBox(height: 16),
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: ProfileScreen.ordersSection, label: Text('My orders')),
                ButtonSegment(value: ProfileScreen.wishlistSection, label: Text('Wishlist')),
              ],
              selected: {_section},
              showSelectedIcon: false,
              onSelectionChanged: (s) => ProfileScreen.selectedSection.value = s.first,
            ),
            const SizedBox(height: 16),
            if (_section == ProfileScreen.ordersSection) const OrderTab() else const WishlistTab(),
          ],
        ),
      ),
    );
  }
}

class _AccountCard extends StatelessWidget {
  const _AccountCard();

  Future<void> _signOut(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('Your cart and wishlist stay on this device.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Log out')),
        ],
      ),
    );
    if (ok == true && context.mounted) await context.read<AuthProvider>().signOut();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (!auth.isSignedIn) {
      return _Card(
        children: [
          const Text('Not logged in', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          const Text(
            'Log in to place orders, follow your orders and see Discover.',
            style: TextStyle(fontSize: 13.5, color: Color(0xFF5F6368)),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => requireLogin(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryGold,
                foregroundColor: AppTheme.textPrimary,
                elevation: 0,
                minimumSize: const Size(0, 44),
              ),
              child: const Text('Log in', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      );
    }

    final d = auth.buyerDetails;
    return _Card(
      children: [
        Text(auth.email ?? 'Signed in', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        const Divider(height: 24),
        Row(
          children: [
            const Expanded(
              child: Text('Checkout details', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const EditBuyerDetailsScreen()),
              ),
              style: TextButton.styleFrom(foregroundColor: AppTheme.secondaryGold),
              child: Text(d == BuyerDetails.empty ? 'Add' : 'Edit', style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
          ],
        ),
        if (d == BuyerDetails.empty)
          const Text(
            'Saved automatically when you place an order, or add them now.',
            style: TextStyle(fontSize: 13, color: Color(0xFF5F6368)),
          )
        else ...[
          if (d.name.isNotEmpty) _Line('Name', d.name),
          if (d.phone.isNotEmpty) _Line('Phone', d.phone),
          if (d.company.isNotEmpty) _Line('Company', d.company),
          if (d.address.isNotEmpty) _Line('Address', d.address),
        ],
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: () => _signOut(context),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.textPrimary,
              side: const BorderSide(color: Color(0xFFDADCE0)),
              minimumSize: const Size(0, 44),
            ),
            child: const Text('Log out', style: TextStyle(fontWeight: FontWeight.w600)),
          ),
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  final List<Widget> children;
  const _Card({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE8EAED)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
    );
  }
}

class _Line extends StatelessWidget {
  final String label;
  final String value;
  const _Line(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(label, style: const TextStyle(fontSize: 13.5, color: Color(0xFF5F6368))),
          ),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 13.5))),
        ],
      ),
    );
  }
}
