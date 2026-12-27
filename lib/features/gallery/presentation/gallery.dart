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
  final List<File> _removed = [];
  int _removals = 0;
  bool _isBusy = false;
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
  Future<int> add() => _add(opensPicker: true);

  /// Adds photos whose picker outlived the app.
  Future<int> addLost() => _add(opensPicker: false);

  Future<int> _add({required bool opensPicker}) async {
    if (_isBusy) return 0;
    _isBusy = true;
    try {
      if (opensPicker) _setAdding(true);
      // Opening the picker would throw away photos that still wait in it.
      final failed = await _copy(await _picker.lost());
      if (!opensPicker) return failed;
      return failed + await _copy(await _picker.pick());
    } finally {
      _isBusy = false;
      _setAdding(false);
    }
  }

  void _setAdding(bool adding) {
    if (_adding == adding) return;
    _adding = adding;
    _notify();
  }

  Future<int> _copy(List<File> chosen) async {
    if (chosen.isEmpty) return 0;
    _setAdding(true);
    // Reading the folder also clears what is left in it from last time.
    await _loading;
    final now = DateTime.now();
    final added = <OwnPhoto>[];
    for (final (place, file) in chosen.indexed) {
      try {
        // Photos chosen together keep their order.
        final at = now.subtract(Duration(microseconds: place));
        added.add(await _library.add(file, at: at));
      } on FileSystemException {
        // Counted below.
      } finally {
        if (_picker.handsOverCopies) await _library.forget(file);
      }
    }
    _own = [..._own, ...added]..sort(PhotoLibrary.compare);
    _notify();
    return chosen.length - added.length;
  }

  /// How many photos were taken out and can still be put back.
  int get removed => _removed.length;

  /// Takes [photo] out. Returns the number of this removal, for
  /// [forgetRemoved].
  Future<int> remove(OwnPhoto photo) async {
    _removed.add(await _library.remove(photo));
    _own = [
      for (final other in _own)
        if (other.id != photo.id) other,
    ];
    _notify();
    return ++_removals;
  }

  /// Puts back everything that was taken out. Returns how many photos failed.
  Future<int> putBackRemoved() async {
    final removed = [..._removed];
    _removed.clear();
    final back = <OwnPhoto>[];
    for (final file in removed) {
      try {
        back.add(await _library.putBack(file));
      } on FileSystemException {
        // Counted below.
      }
    }
    _own = [..._own, ...back]..sort(PhotoLibrary.compare);
    _notify();
    return removed.length - back.length;
  }

  /// Deletes what was taken out, unless more was taken out after [removal]:
  /// all of that can still be put back.
  Future<void> forgetRemoved({required int removal}) async {
    if (removal != _removals) return;
    final removed = [..._removed];
    _removed.clear();
    await Future.wait(removed.map(_library.forget));
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
