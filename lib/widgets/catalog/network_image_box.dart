import 'package:flutter/material.dart';

/// A network image that fills its box, with a neutral placeholder while
/// loading, on error, or when there is no image.
class NetworkImageBox extends StatelessWidget {
  final String? url;
  final BoxFit fit;

  const NetworkImageBox({super.key, required this.url, this.fit = BoxFit.cover});

  @override
  Widget build(BuildContext context) {
    const placeholder = ColoredBox(
      color: Color(0xFFF1F3F4),
      child: Center(child: Icon(Icons.image_outlined, color: Color(0xFFBDC1C6), size: 32)),
    );
    if (url == null || url!.isEmpty) return placeholder;
    return Image.network(
      url!,
      fit: fit,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (_, _, _) => placeholder,
      loadingBuilder: (_, child, progress) => progress == null ? child : placeholder,
    );
  }
}
