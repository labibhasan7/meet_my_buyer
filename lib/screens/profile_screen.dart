import 'package:flutter/material.dart';
import 'package:meet_my_app_buyer/models/product.dart';
import 'package:meet_my_app_buyer/providers/auth_provider.dart';
import 'package:meet_my_app_buyer/providers/buyer_profile_provider.dart';
import 'package:meet_my_app_buyer/providers/order_provider.dart';
import 'package:meet_my_app_buyer/screens/auth/login_screen.dart';
import 'package:meet_my_app_buyer/screens/edit_buyer_details_screen.dart';
import 'package:meet_my_app_buyer/screens/notifications_screen.dart';
import 'package:meet_my_app_buyer/screens/onboarding_screen.dart' show loadInterestChoices;
import 'package:meet_my_app_buyer/screens/profile/complain_screen.dart';
import 'package:meet_my_app_buyer/screens/profile/help_screen.dart';
import 'package:meet_my_app_buyer/screens/rfq/my_rfqs_screen.dart';
import 'package:meet_my_app_buyer/services/location_service.dart';
import 'package:meet_my_app_buyer/theme/app_theme.dart';
import 'package:meet_my_app_buyer/widgets/catalog/category_tile.dart';
import 'package:meet_my_app_buyer/widgets/profile/district_picker.dart';
import 'package:meet_my_app_buyer/widgets/profile/order_tab.dart';
import 'package:meet_my_app_buyer/widgets/profile/wishlist_tab.dart';
import 'package:provider/provider.dart';

const Color _muted = Color(0xFF6B665E);

/// Account, interests & area, My orders and Wishlist.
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
    final signedIn = context.select<AuthProvider, bool>((a) => a.isSignedIn);
    return Scaffold(
      backgroundColor: AppTheme.softSurface,
      appBar: AppBar(
        backgroundColor: AppTheme.primaryGold,
        surfaceTintColor: AppTheme.primaryGold,
        titleSpacing: 16,
        title: Semantics(
          header: true,
          label: 'meetmyproduct',
          child: Image.asset('assets/images/logo_navy.png', height: 34, excludeFromSemantics: true),
        ),
        actions: const [
          Center(child: NotificationBell()),
          SizedBox(width: 12),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await Future.wait([
            if (_section == ProfileScreen.ordersSection) context.read<OrderProvider>().refresh(),
            context.read<BuyerProfileProvider>().refresh(),
          ]);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
          children: [
            const _AccountCard(),
            if (signedIn) ...[const SizedBox(height: 14), const _TasteCard()],
            const SizedBox(height: 16),
            _SectionSwitch(
              selected: _section,
              onChanged: (s) => ProfileScreen.selectedSection.value = s,
            ),
            const SizedBox(height: 14),
            if (_section == ProfileScreen.ordersSection) const OrderTab() else const WishlistTab(),
          ],
        ),
      ),
    );
  }
}

/// White rounded card used on this page.
class _Card extends StatelessWidget {
  final List<Widget> children;
  const _Card({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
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
          const Text('Not logged in',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppTheme.textPrimary)),
          const SizedBox(height: 4),
          const Text(
            'Log in to place orders, follow your orders and see Discover.',
            style: TextStyle(fontSize: 13.5, color: _muted),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: () => requireLogin(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.tierHighlight,
                foregroundColor: AppTheme.textPrimary,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text('Log in', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ),
        ],
      );
    }

    final d = auth.buyerDetails;
    final email = auth.email ?? '';
    final name = d.name.trim().isNotEmpty ? d.name.trim() : (email.contains('@') ? email.split('@').first : 'Buyer');
    void open(Widget screen) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

    return _Card(
      children: [
        Row(
          children: [
            Container(
              width: 64,
              height: 64,
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: AppTheme.tierHighlight, shape: BoxShape.circle),
              child: Text(
                name[0].toUpperCase(),
                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppTheme.textPrimary)),
                  if (email.isNotEmpty)
                    Text(email,
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5, color: _muted)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.hairline),
          ),
          child: Material(
            color: Colors.white,
            child: Column(
              children: [
                _MenuRow(
                  icon: Icons.request_quote_outlined,
                  title: 'My RFQs',
                  subtitle: 'Ask sellers for a price on what you need',
                  onTap: () => open(const MyRfqsScreen()),
                ),
                const Divider(height: 1, color: AppTheme.hairline),
                _MenuRow(
                  icon: Icons.location_on_outlined,
                  title: 'Addresses',
                  subtitle: d.address.isNotEmpty ? d.address : 'Manage delivery addresses',
                  onTap: () => open(const EditBuyerDetailsScreen()),
                ),
                const Divider(height: 1, color: AppTheme.hairline),
                _MenuRow(
                  icon: Icons.report_outlined,
                  title: 'Complain',
                  subtitle: 'Report a problem with an order',
                  onTap: () => open(const ComplainScreen()),
                ),
                const Divider(height: 1, color: AppTheme.hairline),
                _MenuRow(
                  icon: Icons.help_outline,
                  title: 'Help',
                  subtitle: 'FAQs and contact support',
                  onTap: () => open(const HelpScreen()),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: OutlinedButton.icon(
            onPressed: () => _signOut(context),
            icon: const Icon(Icons.logout, size: 18),
            label: const Text('Log out', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFB3202A),
              side: const BorderSide(color: AppTheme.hairline, width: 1.5),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
      ],
    );
  }
}

/// The buyer's area and interests, which personalise Home and Discover.
class _TasteCard extends StatefulWidget {
  const _TasteCard();

  @override
  State<_TasteCard> createState() => _TasteCardState();
}

class _TasteCardState extends State<_TasteCard> {
  bool _locating = false;

  void _show(String? error, [String? done]) {
    final message = error ?? done;
    if (message == null || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _changeArea() async {
    final provider = context.read<BuyerProfileProvider>();
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(title: const Text('Use my location'), onTap: () => Navigator.of(ctx).pop('gps')),
            ListTile(title: const Text('Choose district'), onTap: () => Navigator.of(ctx).pop('pick')),
            if (provider.profile?.district != null)
              ListTile(title: const Text('Remove my area'), onTap: () => Navigator.of(ctx).pop('clear')),
          ],
        ),
      ),
    );
    if (!mounted || choice == null) return;
    if (choice == 'clear') {
      _show(await provider.setDistrict(null));
    } else if (choice == 'pick') {
      final d = await showDistrictPicker(context, current: provider.profile?.district);
      if (d != null) _show(await provider.setDistrict(d.name));
    } else {
      setState(() => _locating = true);
      final result = await LocationService().detectDistrict();
      if (!mounted) return;
      setState(() => _locating = false);
      if (result.district == null) return _show(result.problem);
      _show(await provider.setDistrict(result.district!.name), 'Your area is now ${result.district!.name}.');
    }
  }

  Future<void> _editInterests() async {
    final provider = context.read<BuyerProfileProvider>();
    final current = provider.profile?.interests.where((i) => i.picked).map((i) => i.category).toSet() ?? {};
    final picked = await showModalBottomSheet<Set<String>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _InterestPickerSheet(initial: current),
    );
    if (picked != null && mounted) _show(await provider.setPickedInterests(picked.toList()));
  }

  Future<void> _clearHistory() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear search history?'),
        content: const Text('Your searches and the interests learned from them will be removed.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Clear')),
        ],
      ),
    );
    if (ok == true && mounted) {
      _show(await context.read<BuyerProfileProvider>().clearSearchHistory(), 'Search history cleared.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<BuyerProfileProvider>();
    final profile = provider.profile;
    if (profile == null) {
      // Not loaded (yet), or the server doesn't support it yet.
      return const SizedBox.shrink();
    }
    final interests = profile.interests;

    return _Card(
      children: [
        const Text('Interests & area',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppTheme.textPrimary)),
        const SizedBox(height: 4),
        const Text('Used to show matching products and nearby sellers first.',
            style: TextStyle(fontSize: 12.5, color: _muted)),
        const SizedBox(height: 14),
        Row(
          children: [
            const SizedBox(width: 80, child: Text('Area', style: TextStyle(fontSize: 13.5, color: _muted))),
            Expanded(
              child: Text(
                profile.district == null ? 'Not set' : '${profile.district}, ${profile.division} division',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: profile.district == null ? _muted : AppTheme.textPrimary,
                ),
              ),
            ),
            _locating
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : _LinkButton(label: profile.district == null ? 'Set' : 'Change', onTap: _changeArea),
          ],
        ),
        const Divider(height: 24, color: AppTheme.hairline),
        Row(
          children: [
            const Expanded(child: Text('Interests', style: TextStyle(fontSize: 13.5, color: _muted))),
            _LinkButton(label: 'Edit', onTap: _editInterests),
          ],
        ),
        const SizedBox(height: 8),
        if (interests.isEmpty)
          const Text('No interests yet. Pick some, or search, and they will appear here.',
              style: TextStyle(fontSize: 13, color: _muted))
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final i in interests)
                InputChip(
                  label: Text(i.category),
                  labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                  backgroundColor: i.picked ? AppTheme.priceSurface : AppTheme.softSurface,
                  side: BorderSide(color: i.picked ? AppTheme.priceBorder : AppTheme.hairline),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  tooltip: i.picked ? 'You picked this' : 'Learned from your searches',
                  deleteButtonTooltipMessage: 'Remove ${i.category}',
                  onDeleted: () async => _show(await context.read<BuyerProfileProvider>().removeInterest(i.category)),
                ),
            ],
          ),
        if (interests.any((i) => !i.picked)) ...[
          const SizedBox(height: 6),
          const Text('Grey ones were learned from your searches.', style: TextStyle(fontSize: 12, color: _muted)),
        ],
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: _clearHistory,
            style: TextButton.styleFrom(foregroundColor: _muted, padding: EdgeInsets.zero),
            child: const Text('Clear search history', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          ),
        ),
      ],
    );
  }
}

/// One tappable row in the account card: icon tile, title, subtitle, chevron.
class _MenuRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  const _MenuRow({required this.icon, required this.title, required this.subtitle, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(color: AppTheme.priceSurface, borderRadius: BorderRadius.circular(10)),
                child: Icon(icon, size: 20, color: AppTheme.textPrimary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
                    const SizedBox(height: 1),
                    Text(subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5, color: _muted)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: _muted),
            ],
          ),
        ),
      ),
    );
  }
}

class _LinkButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _LinkButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary,
            decoration: TextDecoration.underline,
          ),
        ),
      ),
    );
  }
}

/// Pick interest categories (photo tiles). Pops with the chosen set.
class _InterestPickerSheet extends StatefulWidget {
  final Set<String> initial;
  const _InterestPickerSheet({required this.initial});

  @override
  State<_InterestPickerSheet> createState() => _InterestPickerSheetState();
}

class _InterestPickerSheetState extends State<_InterestPickerSheet> {
  late final Set<String> _picked = {...widget.initial};
  late final Future<List<Category>> _choices = loadInterestChoices();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.8,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 8, 4),
            child: Row(
              children: [
                const Expanded(
                  child: Text('Your interests',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppTheme.textPrimary)),
                ),
                IconButton(
                    tooltip: 'Close', onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.close)),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Category>>(
              future: _choices,
              builder: (context, snap) {
                if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 14,
                    children: [
                      for (final c in snap.data!)
                        CategoryTile(
                          name: c.name,
                          imageUrl: c.imageUrl,
                          size: 72,
                          selected: _picked.contains(c.name),
                          onTap: () => setState(() => _picked.contains(c.name) ? _picked.remove(c.name) : _picked.add(c.name)),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(_picked),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.tierHighlight,
                    foregroundColor: AppTheme.textPrimary,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: const Text('Save', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "My orders | Wishlist" switch: grey track, yellow selected pill.
class _SectionSwitch extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onChanged;
  const _SectionSwitch({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    Widget tab(int value, String label) => Expanded(
          child: Semantics(
            button: true,
            selected: selected == value,
            child: GestureDetector(
              onTap: () => onChanged(value),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected == value ? AppTheme.tierHighlight : Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: selected == value ? FontWeight.w800 : FontWeight.w600,
                    color: selected == value ? AppTheme.textPrimary : const Color(0xFF55514A),
                  ),
                ),
              ),
            ),
          ),
        );
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: const Color(0xFFE9E6E0), borderRadius: BorderRadius.circular(18)),
      child: Row(
        children: [
          tab(ProfileScreen.ordersSection, 'My orders'),
          tab(ProfileScreen.wishlistSection, 'Wishlist'),
        ],
      ),
    );
  }
}
