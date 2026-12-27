import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:image_picker_android/image_picker_android.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';

/// Lets the person choose photos in the picker of the phone. The app sees only
/// the photos that were chosen, so it needs no permission.
class PhotoPicker {
  PhotoPicker({ImagePicker? picker}) : _picker = picker ?? ImagePicker() {
    // The photo picker of the system instead of a choice of file managers.
    if (ImagePickerPlatform.instance case final ImagePickerAndroid android) {
      android.useAndroidPhotoPicker = true;
    }
  }

  final ImagePicker _picker;

  /// The chosen photos, none when the picker was closed.
  Future<List<File>> pick() async =>
      _files(await _picker.pickMultiImage(requestFullMetadata: false));

  /// Photos chosen while Android had closed the app to free memory.
  Future<List<File>> lost() async {
    if (!Platform.isAndroid) return const [];
    return _files((await _picker.retrieveLostData()).files ?? const []);
  }

  /// Phones hand over a temporary copy, computers the original file.
  bool get handsOverCopies => Platform.isAndroid || Platform.isIOS;

  static List<File> _files(List<XFile> chosen) => [
    for (final photo in chosen) File(photo.path),
  ];
}
