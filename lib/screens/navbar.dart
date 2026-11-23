import 'package:flutter/material.dart';
import 'package:meet_my_app_buyer/screens/cart.dart';
import 'package:meet_my_app_buyer/screens/feed_sceen.dart';
import 'package:meet_my_app_buyer/screens/home.dart';
import 'package:meet_my_app_buyer/screens/profile_screen.dart';
import 'package:meet_my_app_buyer/screens/messages_screen.dart';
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

  @override
  void initState() {
    super.initState();
    MainScreen.selectedTab.addListener(_onTabChanged);
  }

  @override
  void dispose() {
    MainScreen.selectedTab.removeListener(_onTabChanged);
    super.dispose();
  }

  void _onTabChanged() => setState(() {});

  final List<Widget> _screens = [
    HomeScreen(),
    MessagesScreen(),
    LoginRequired(
      title: 'Discover',
      message: 'Log in to see the latest posts from sellers.',
      child: FeedScreen(),
    ),
    CartScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) => MainScreen.selectedTab.value = index,
        selectedItemColor: const Color(0xFFB8860B), // golden color
        unselectedItemColor: Colors.grey,
        showUnselectedLabels: true,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Home',
          ),

          BottomNavigationBarItem(
            icon: Icon(Icons.chat_bubble_outline),
            activeIcon: Icon(Icons.chat_bubble),
            label: 'Messages',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.explore_outlined),
            activeIcon: Icon(Icons.explore),
            label: 'Discover',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.shopping_cart_outlined),
            activeIcon: Icon(Icons.shopping_cart),
            label: 'Cart',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
