import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'photo.dart';

/// Keeps copies of the photos that the person added, in a folder of the app.
///
/// The folder is the only record: a photo is there or it is not. The name of a
/// file is the moment it was added and its place among the photos added with
/// it.
class PhotoLibrary {
  PhotoLibrary({Future<Directory> Function()? folder})
    : _folder = folder ?? _privateFolder;

  static const _unfinished = '.part';
  static const _removed = '.removed';
  static final _name = RegExp(r'^(\d{16})-\d{3}(\.[a-z0-9]{1,5})?$');

  final Future<Directory> Function() _folder;

  static Future<Directory> _privateFolder() async {
    final base = await getApplicationSupportDirectory();
    return Directory('${base.path}${Platform.pathSeparator}photos');
  }

  /// The photos, the latest first. Photos added together keep their order.
  Future<List<OwnPhoto>> load() async {
    final folder = await _folder();
    if (!await folder.exists()) return const [];

    final photos = <OwnPhoto>[];
    await for (final entry in folder.list()) {
      if (entry is! File) continue;
      if (entry.path.endsWith(_unfinished) || entry.path.endsWith(_removed)) {
        // Left over from a copy or a removal that the app did not finish.
        await forget(entry);
      } else if (_read(entry) case final photo?) {
        photos.add(photo);
      }
    }
    return photos..sort(compare);
  }

  /// Copies [picked] into the app. It shows up only once it is complete.
  Future<OwnPhoto> add(
    File picked, {
    required DateTime at,
    int place = 0,
  }) async {
    final folder = await (await _folder()).create(recursive: true);
    final moment = '${at.microsecondsSinceEpoch}'.padLeft(16, '0');
    final name =
        '$moment-${'$place'.padLeft(3, '0')}${_extension(picked.path)}';
    final target = '${folder.path}${Platform.pathSeparator}$name';

    final copy = File('$target$_unfinished');
    try {
      await picked.copy(copy.path);
      return _read(await copy.rename(target))!;
    } catch (_) {
      await forget(copy);
      rethrow;
    }
  }

  /// Takes [photo] out of the gallery. Until [forget] it can be put back.
  Future<File> remove(OwnPhoto photo) =>
      photo.file.rename('${photo.file.path}$_removed');

  Future<OwnPhoto> putBack(File removed) async {
    final path = removed.path;
    final file = await removed.rename(
      path.substring(0, path.length - _removed.length),
    );
    return _read(file)!;
  }

  /// Deletes a file that is no longer part of the gallery. What cannot be
  /// deleted now is tried again when the app opens the next time.
  Future<void> forget(File file) async {
    try {
      if (await file.exists()) await file.delete();
    } on FileSystemException {
      return;
    }
  }

  static int compare(OwnPhoto a, OwnPhoto b) {
    final latest = b.addedAt.compareTo(a.addedAt);
    return latest != 0 ? latest : a.file.path.compareTo(b.file.path);
  }

  static OwnPhoto? _read(File file) {
    final name = _name.firstMatch(file.uri.pathSegments.last);
    if (name == null) return null;
    final moment = int.parse(name[1]!);
    return OwnPhoto(file, DateTime.fromMicrosecondsSinceEpoch(moment));
  }

  static String _extension(String path) =>
      RegExp(r'\.[a-z0-9]{1,5}$').stringMatch(path.toLowerCase()) ?? '';
}
