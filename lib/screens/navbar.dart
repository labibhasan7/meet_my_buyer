import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:meet_my_app_buyer/screens/product_detail_screen.dart';
import 'package:meet_my_app_buyer/providers/buyer_profile_provider.dart';
import 'package:meet_my_app_buyer/providers/chat_provider.dart';
import 'package:meet_my_app_buyer/screens/cart.dart';
import 'package:meet_my_app_buyer/screens/feed_sceen.dart';
import 'package:meet_my_app_buyer/screens/home.dart';
import 'package:meet_my_app_buyer/screens/profile_screen.dart';
import 'package:meet_my_app_buyer/screens/messages_screen.dart';
import 'package:meet_my_app_buyer/screens/onboarding_screen.dart';
import 'package:meet_my_app_buyer/theme/app_theme.dart';
import 'package:provider/provider.dart';
import 'package:meet_my_app_buyer/widgets/auth/login_required.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  static const int homeTab = 0;
  static const int cartTab = 3;
  static const int profileTab = 4;

  /// The selected bottom tab. Other screens set it to switch tabs.
  static final ValueNotifier<int> selectedTab = ValueNotifier(homeTab);

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int get _selectedIndex => MainScreen.selectedTab.value;
  late final BuyerProfileProvider _profile;
  bool _onboardingShown = false;

  @override
  void initState() {
    super.initState();
    MainScreen.selectedTab.addListener(_onTabChanged);
    _profile = context.read<BuyerProfileProvider>();
    _profile.addListener(_maybeOnboard);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _maybeOnboard();
      _openSharedProduct();
    });
  }

  /// A shared product link (`https://…/?product=ID`) opens that product.
  void _openSharedProduct() {
    if (!kIsWeb) return;
    final id = Uri.base.queryParameters['product'];
    if (id == null || id.isEmpty || !mounted) return;
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => ProductDetailScreen(productId: id)));
  }

  @override
  void dispose() {
    MainScreen.selectedTab.removeListener(_onTabChanged);
    _profile.removeListener(_maybeOnboard);
    super.dispose();
  }

  void _onTabChanged() => setState(() {});

  /// After the first login: ask for interests and area (once per session).
  void _maybeOnboard() {
    if (!mounted || _onboardingShown || !_profile.needsOnboarding) return;
    _onboardingShown = true;
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(fullscreenDialog: true, builder: (_) => const OnboardingScreen()),
    );
  }

  final List<Widget> _screens = [
    const HomeScreen(),
    const MessagesScreen(),
    const LoginRequired(
      title: 'Discover',
      message: 'Log in to see the latest posts from sellers.',
      child: FeedScreen(),
    ),
    const CartScreen(),
    const ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_selectedIndex],
      bottomNavigationBar: NavigationBarTheme(
        data: NavigationBarThemeData(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          indicatorColor: AppTheme.tierHighlight,
          height: 66,
          labelTextStyle: WidgetStateProperty.resolveWith(
            (states) => TextStyle(
              fontSize: 12,
              fontWeight: states.contains(WidgetState.selected) ? FontWeight.w800 : FontWeight.w500,
              color: states.contains(WidgetState.selected) ? AppTheme.textPrimary : const Color(0xFF6B665E),
            ),
          ),
          iconTheme: WidgetStateProperty.resolveWith(
            (states) => IconThemeData(
              size: 22,
              color: states.contains(WidgetState.selected) ? AppTheme.textPrimary : const Color(0xFF6B665E),
            ),
          ),
        ),
        child: DecoratedBox(
          decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppTheme.hairline))),
          child: NavigationBar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (index) => MainScreen.selectedTab.value = index,
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            destinations: const [
              NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
              NavigationDestination(
                icon: _UnreadBadge(child: Icon(Icons.chat_bubble_outline)),
                selectedIcon: _UnreadBadge(child: Icon(Icons.chat_bubble)),
                label: 'Messages',
              ),
              NavigationDestination(
                icon: Icon(Icons.explore_outlined),
                selectedIcon: Icon(Icons.explore),
                label: 'Discover',
              ),
              NavigationDestination(
                icon: Icon(Icons.shopping_cart_outlined),
                selectedIcon: Icon(Icons.shopping_cart),
                label: 'Cart',
              ),
              NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profile'),
            ],
          ),
        ),
      ),
    );
  }
}

/// Unread message count on the Messages tab.
class _UnreadBadge extends StatelessWidget {
  final Widget child;
  const _UnreadBadge({required this.child});

  @override
  Widget build(BuildContext context) {
    final count = context.select<ChatProvider, int>((c) => c.unreadCount);
    return Badge(
      isLabelVisible: count > 0,
      label: Text(count > 99 ? '99+' : '$count'),
      child: child,
    );
  }
}
