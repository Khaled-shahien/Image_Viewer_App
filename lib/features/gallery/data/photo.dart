import 'dart:io';

import 'package:flutter/painting.dart';

/// One picture of the gallery.
sealed class Photo {
  const Photo();

  /// Stays the same while the gallery changes around it.
  String get id;

  /// The picture as it is stored.
  ImageProvider get original;

  /// A small copy for tiles and thumbnails. Everything that shows one asks for
  /// the same size, so that it is decoded only once.
  ImageProvider get thumbnail => fitted(900);

  /// The picture, decoded to at most [side] pixels in each direction. Photos
  /// of a modern phone would otherwise take up to 200 MB of memory each.
  ImageProvider fitted(int side) => ResizeImage(
    original,
    width: side,
    height: side,
    policy: ResizeImagePolicy.fit,
  );
}

/// A picture that comes with the app.
class SamplePhoto extends Photo {
  const SamplePhoto(this._path, this.title);

  final String _path;
  final String title;

  @override
  String get id => _path;

  @override
  ImageProvider get original => AssetImage(_path);
}

/// A photo that the person added. The app keeps its own copy in [file].
class OwnPhoto extends Photo {
  const OwnPhoto(this.file, this.addedAt);

  final File file;
  final DateTime addedAt;

  @override
  String get id => file.path;

  @override
  ImageProvider get original => FileImage(file);
}

const samplePhotos = <SamplePhoto>[
  SamplePhoto('assets/images/sample1.jpg', 'Man with sunglasses and a coffee'),
  SamplePhoto('assets/images/sample2.jpg', 'Man in a green hoodie'),
  SamplePhoto('assets/images/sample3.jpg', 'Boy in a teal sweater'),
  SamplePhoto('assets/images/sample4.jpg', 'Girl in a green hoodie'),
  SamplePhoto('assets/images/sample5.jpg', 'Boy hugging a dog'),
];
