import 'package:flutter/material.dart';
import 'package:meet_my_app_buyer/screens/profile/placeholder_page.dart';

// TODO: replace with a complaint form once the backend has an endpoint for it.
class ComplainScreen extends StatelessWidget {
  const ComplainScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderPage(
      title: 'Complain',
      icon: Icons.report_outlined,
      message: 'Reporting a problem with an order is coming soon.',
    );
  }
}
