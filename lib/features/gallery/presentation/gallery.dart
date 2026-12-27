import 'dart:io';

import 'package:flutter/foundation.dart';

import '../data/photo.dart';
import '../data/photo_library.dart';
import '../data/photo_picker.dart';

/// The photos on show: those of the person first, then the samples.
class Gallery extends ChangeNotifier {
  Gallery({PhotoLibrary? library, PhotoPicker? picker})
    : _library = library ?? PhotoLibrary(),
      _picker = picker ?? PhotoPicker();

  /// A browser has no folder to keep photos in, so it shows the samples only.
  static const canAdd = !kIsWeb;

  final PhotoLibrary _library;
  final PhotoPicker _picker;
  Future<void> _loading = Future.value();

  List<OwnPhoto> _own = const [];
  bool _adding = false;
  bool _loadFailed = false;
  bool _disposed = false;

  List<OwnPhoto> get own => _own;
  List<Photo> get photos => [..._own, ...samplePhotos];

  /// True while the picker is open or photos are being copied.
  bool get adding => _adding;

  /// True when the photos of the person are there but could not be read.
  bool get loadFailed => _loadFailed;

  Future<void> load() => _loading = _load();

  Future<void> _load() async {
    if (!canAdd) return;
    try {
      _own = await _library.load();
      _loadFailed = false;
    } on Exception {
      _loadFailed = true;
    }
    _notify();
  }

  /// Opens the picker and keeps what was chosen. Returns how many photos could
  /// not be added.
  Future<int> add() => _add(_picker.pick);

  /// Adds photos whose picker outlived the app.
  Future<int> addLost() => _add(_picker.lost);

  Future<int> _add(Future<List<File>> Function() choose) async {
    if (_adding) return 0;
    _adding = true;
    _notify();
    var failed = 0;
    try {
      final chosen = await choose();
      // Reading the folder also clears what is left in it from last time.
      await _loading;
      final now = DateTime.now();
      for (final (place, file) in chosen.indexed) {
        try {
          final photo = await _library.add(file, at: now, place: place);
          _own = [..._own, photo]..sort(PhotoLibrary.compare);
          if (PhotoPicker.handsOverCopies) await _library.forget(file);
        } on FileSystemException {
          failed++;
        }
      }
    } finally {
      _adding = false;
      _notify();
    }
    return failed;
  }

  /// Takes [photo] out and returns what [putBack] and [forget] need.
  Future<File> remove(OwnPhoto photo) async {
    final removed = await _library.remove(photo);
    _own = [
      for (final other in _own)
        if (other.id != photo.id) other,
    ];
    _notify();
    return removed;
  }

  Future<OwnPhoto> putBack(File removed) async {
    final photo = await _library.putBack(removed);
    _own = [..._own, photo]..sort(PhotoLibrary.compare);
    _notify();
    return photo;
  }

  Future<void> forget(File removed) => _library.forget(removed);

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
