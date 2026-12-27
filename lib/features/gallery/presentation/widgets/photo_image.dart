import 'package:material_ui/material_ui.dart';

import '../../data/photo.dart';

/// A small copy of [photo] that fills its box.
class PhotoThumbnail extends StatelessWidget {
  const PhotoThumbnail(this.photo, {super.key, this.fit = BoxFit.cover});

  final Photo photo;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) => Image(
    image: photo.thumbnail,
    fit: fit,
    gaplessPlayback: true,
    // The tile or button around it says what it shows.
    excludeFromSemantics: true,
    errorBuilder: (_, _, _) => ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Icon(
        Icons.broken_image_outlined,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );
}

/// What a person reads about [photo].
String describePhoto(BuildContext context, Photo photo) => switch (photo) {
  SamplePhoto(:final title) => title,
  OwnPhoto(:final addedAt) =>
    'Added ${MaterialLocalizations.of(context).formatShortDate(addedAt)}',
};
