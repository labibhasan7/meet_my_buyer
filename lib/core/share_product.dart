import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:share_plus/share_plus.dart';

/// The buyer website (product links open here).
const kBuyerWebUrl = String.fromEnvironment('BUYER_WEB_URL', defaultValue: 'https://meet-my-buyer.vercel.app');

/// Link that opens a product in the buyer app (web).
String productLink(String productId) => '$kBuyerWebUrl/?product=$productId';

/// Opens the phone's share menu (WhatsApp, Messenger, copy link…) with the
/// product's name, price and link. Where sharing isn't available (some
/// desktop browsers) the text is copied instead.
Future<void> shareProduct(
  BuildContext context, {
  required String productId,
  required String name,
  String? price,
  String? moq,
}) async {
  final lines = [
    name,
    if (price != null && price.isNotEmpty) price,
    if (moq != null && moq.isNotEmpty) 'Minimum order: $moq',
    productLink(productId),
  ];
  final text = lines.join('\n');
  final messenger = ScaffoldMessenger.of(context);
  final box = context.findRenderObject() as RenderBox?;
  try {
    final result = await SharePlus.instance.share(ShareParams(
      text: text,
      subject: name,
      sharePositionOrigin: box == null ? null : box.localToGlobal(Offset.zero) & box.size,
    ));
    if (result.status == ShareResultStatus.unavailable) throw StateError('unavailable');
  } catch (_) {
    await Clipboard.setData(ClipboardData(text: text));
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Product link copied'), behavior: SnackBarBehavior.floating));
  }
}
