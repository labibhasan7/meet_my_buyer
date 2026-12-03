import 'package:flutter/material.dart';
import 'package:meet_my_app_buyer/models/rfq.dart';
import 'package:meet_my_app_buyer/screens/rfq/create_rfq_screen.dart';

/// What the buyer chose on [RfqPostedScreen].
enum RfqPostedAction { viewRequests, postAnother }

/// "Your request is live" — shown right after posting an RFQ.
/// Pops with an [RfqPostedAction], or null when closed.
class RfqPostedScreen extends StatelessWidget {
  final Rfq rfq;
  const RfqPostedScreen({super.key, required this.rfq});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kRfqBg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(0, 12, 16, 0),
                    child: Material(
                      color: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: const BorderSide(color: kRfqBorder),
                      ),
                      child: IconButton(
                        tooltip: 'Close',
                        icon: const Icon(Icons.close_rounded, color: kRfqInk),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    children: [
                      Center(
                        child: Container(
                          width: 118,
                          height: 118,
                          decoration: const BoxDecoration(color: Color(0xFFFDF0B4), shape: BoxShape.circle),
                          alignment: Alignment.center,
                          child: Container(
                            width: 84,
                            height: 84,
                            decoration: const BoxDecoration(color: kRfqYellow, shape: BoxShape.circle),
                            child: const Icon(Icons.check_rounded, size: 40, color: kRfqInk),
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),
                      const Text(
                        'Your request is live',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: kRfqInk, letterSpacing: -0.6),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        "Sellers can now see it. You'll get a message for every new offer.",
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 14.5, height: 1.5, color: kRfqSub),
                      ),
                      const SizedBox(height: 24),
                      _Card(
                        child: Row(
                          children: [
                            _Thumb(url: rfq.imageUrl),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(rfq.productName,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: kRfqInk)),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${rfqMoney(rfq.quantity)} pieces · Target ৳${rfqMoney(rfq.targetPrice)} / piece',
                                    style: const TextStyle(fontSize: 13.5, color: kRfqSub),
                                  ),
                                  const SizedBox(height: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFDF0B4),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(rfq.category,
                                        style: const TextStyle(
                                            fontSize: 12.5, fontWeight: FontWeight.w700, color: kRfqInk)),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      const _Card(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('What happens next',
                                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: kRfqInk)),
                            SizedBox(height: 14),
                            _Step(1, 'Sellers review your request and message you with an offer.', strong: true),
                            _Step(2, 'Compare price and quantity side by side.'),
                            _Step(3, 'Accept the best offer and place your order.', last: true),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  child: Column(
                    children: [
                      RfqButton(
                        label: 'View my requests',
                        onPressed: () => Navigator.of(context).pop(RfqPostedAction.viewRequests),
                      ),
                      const SizedBox(height: 10),
                      RfqButton(
                        label: 'Post another request',
                        primary: false,
                        onPressed: () => Navigator.of(context).pop(RfqPostedAction.postAnother),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: kRfqBorder),
      ),
      child: child,
    );
  }
}

class _Thumb extends StatelessWidget {
  final String? url;
  const _Thumb({required this.url});

  @override
  Widget build(BuildContext context) {
    const placeholder = Center(child: Icon(Icons.image_outlined, color: kRfqInk));
    return SizedBox(
      width: 82,
      height: 82,
      child: url == null
          ? CustomPaint(
              foregroundPainter: const RfqDashedBorder(color: kRfqYellowLine, radius: 12),
              child: Container(
                decoration: BoxDecoration(color: kRfqYellowSoft, borderRadius: BorderRadius.circular(12)),
                child: placeholder,
              ),
            )
          : ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(url!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const ColoredBox(color: kRfqYellowSoft, child: placeholder)),
            ),
    );
  }
}

class _Step extends StatelessWidget {
  final int n;
  final String text;
  final bool strong;
  final bool last;
  const _Step(this.n, this.text, {this.strong = false, this.last = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: strong ? kRfqYellow : const Color(0xFFFDF0B4),
              shape: BoxShape.circle,
            ),
            child: Text('$n', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: kRfqInk)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(text, style: const TextStyle(fontSize: 14.5, height: 1.45, color: kRfqInk)),
            ),
          ),
        ],
      ),
    );
  }
}
