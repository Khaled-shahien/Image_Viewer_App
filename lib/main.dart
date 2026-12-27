import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'features/gallery/presentation/gallery.dart';
import 'features/gallery/presentation/screens/gallery_screen.dart';

void main() {
  runApp(const ImageViewerApp());
}

class ImageViewerApp extends StatelessWidget {
  const ImageViewerApp({super.key, this.gallery});

  /// Replaced in tests.
  final Gallery? gallery;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Image Viewer',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      home: GalleryScreen(gallery: gallery),
    );
  }
}
