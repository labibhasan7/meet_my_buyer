import 'dart:async';

import 'package:flutter/material.dart';
import 'package:meet_my_app_buyer/models/store.dart';
import 'package:meet_my_app_buyer/screens/auth/login_screen.dart';
import 'package:meet_my_app_buyer/screens/product_detail_screen.dart';
import 'package:meet_my_app_buyer/screens/store_screen.dart';
import 'package:meet_my_app_buyer/widgets/catalog/network_image_box.dart';

/// Home promo slider. Banners are managed in Supabase (table `banners`).
/// Shows nothing while loading, on error, or when there are no banners.
class PromoSlider extends StatelessWidget {
  final Future<List<PromoBanner>> banners;
  const PromoSlider({super.key, required this.banners});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<PromoBanner>>(
      future: banners,
      builder: (context, snap) {
        final list = snap.data ?? const <PromoBanner>[];
        if (list.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: _Slider(banners: list),
        );
      },
    );
  }
}

class _Slider extends StatefulWidget {
  final List<PromoBanner> banners;
  const _Slider({required this.banners});

  @override
  State<_Slider> createState() => _SliderState();
}

class _SliderState extends State<_Slider> {
  static const Duration _interval = Duration(seconds: 5);

  final _controller = PageController();
  Timer? _timer;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    if (widget.banners.length < 2) return;
    _timer = Timer.periodic(_interval, (_) {
      if (!mounted || !_controller.hasClients) return;
      final next = (_index + 1) % widget.banners.length;
      _controller.animateToPage(next, duration: const Duration(milliseconds: 400), curve: Curves.easeOut);
    });
  }

  Future<void> _open(PromoBanner b) async {
    final id = b.linkId;
    if (id == null) return;
    if (b.linkType == 'product') {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => ProductDetailScreen(productId: id)));
    } else if (b.linkType == 'store') {
      final ok = await requireLogin(context, reason: 'Log in to view this store.');
      if (!ok || !mounted) return;
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => StoreScreen(sellerId: id)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final banners = widget.banners;
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: AspectRatio(
            aspectRatio: 2.4,
            child: PageView.builder(
              controller: _controller,
              itemCount: banners.length,
              onPageChanged: (i) {
                setState(() => _index = i);
                _startTimer(); // A manual swipe restarts the countdown.
              },
              itemBuilder: (_, i) {
                final b = banners[i];
                final image = NetworkImageBox(url: b.imageUrl);
                return Semantics(
                  label: b.title,
                  button: b.linkId != null,
                  child: b.linkId == null ? image : InkWell(onTap: () => _open(b), child: image),
                );
              },
            ),
          ),
        ),
        if (banners.length > 1)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < banners.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == _index ? 16 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: i == _index ? const Color(0xFFB8860B) : const Color(0xFFDADCE0),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
