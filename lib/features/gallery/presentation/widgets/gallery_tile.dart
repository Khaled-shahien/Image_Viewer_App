import 'package:material_ui/material_ui.dart';

import '../../data/photo.dart';
import 'photo_image.dart';

class GalleryTile extends StatelessWidget {
  const GalleryTile({
    super.key,
    required this.photo,
    required this.label,
    required this.onTap,
  });

  final Photo photo;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      image: true,
      label: label,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Hero(tag: photo.id, child: PhotoThumbnail(photo)),
            // Above the picture, where a touch or the focus can be seen.
            Material(
              type: MaterialType.transparency,
              child: InkWell(onTap: onTap),
            ),
          ],
        ),
      ),
    );
  }
}
