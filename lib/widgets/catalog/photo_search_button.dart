import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

/// Asks the buyer for a photo to search with: camera or gallery (gallery
/// only on web). Returns null if they cancel.
Future<XFile?> pickSearchPhoto(BuildContext context) async {
  ImageSource? source = ImageSource.gallery;
  if (!kIsWeb) {
    source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 4),
              child: Text(
                'Search with a photo of the product',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
  if (source == null) return null;
  try {
    return await ImagePicker().pickImage(source: source, maxWidth: 1280, imageQuality: 85);
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text("Couldn't open the camera or gallery.")));
    }
    return null;
  }
}

/// Camera icon for search bars.
class PhotoSearchButton extends StatelessWidget {
  final VoidCallback onPressed;
  final Color? color;

  const PhotoSearchButton({super.key, required this.onPressed, this.color});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Search by photo',
      icon: Icon(Icons.photo_camera_outlined, size: 20, color: color),
      onPressed: onPressed,
    );
  }
}
