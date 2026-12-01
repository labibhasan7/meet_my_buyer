import 'package:flutter/material.dart';
import 'package:meet_my_app_buyer/screens/profile/placeholder_page.dart';

// TODO: add FAQs and support contact details.
class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderPage(
      title: 'Help',
      icon: Icons.help_outline,
      message: 'FAQs and support contact details are coming soon.',
    );
  }
}
