import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image_viewer_app/features/gallery/data/photo_library.dart';
import 'package:image_viewer_app/features/gallery/data/photo_picker.dart';
import 'package:image_viewer_app/features/gallery/presentation/gallery.dart';
import 'package:image_viewer_app/main.dart';
import 'package:material_ui/material_ui.dart';

/// A picture that every phone can read.
File samplePicture([int number = 1]) => File('assets/images/sample$number.jpg');

class FakePicker implements PhotoPicker {
  List<File> chosen = [];
  List<File> lostPhotos = [];
  Object? failure;

  @override
  bool handsOverCopies = false;

  /// Set to keep the picker open.
  Completer<void>? closing;

  @override
  Future<List<File>> pick() async {
    await closing?.future;
    if (failure != null) throw failure!;
    return chosen;
  }

  @override
  Future<List<File>> lost() async {
    final waiting = lostPhotos;
    lostPhotos = [];
    return waiting;
  }
}

/// A library in a folder that disappears after the test.
Directory useFolder() {
  final folder = Directory.systemTemp.createTempSync('image_viewer_test');
  addTearDown(() {
    try {
      folder.deleteSync(recursive: true);
    } on FileSystemException {
      // Windows keeps a picture that is still being read. It is a temporary
      // folder, so it may stay.
      return;
    }
  });
  return Directory('${folder.path}${Platform.pathSeparator}photos');
}

/// The app on a screen of [size], with its own folder and picker.
class App {
  App._(this.tester, this.folder, this.picker, this.library)
    : gallery = Gallery(library: library, picker: picker);

  final WidgetTester tester;
  final Directory folder;
  final FakePicker picker;
  final PhotoLibrary library;
  final Gallery gallery;

  static Future<App> open(
    WidgetTester tester, {
    int own = 0,
    List<File> lost = const [],
    Size size = const Size(390, 844),
    double textScale = 1,
    bool reduceMotion = false,
    bool screenReader = false,
    Brightness brightness = Brightness.light,
    PhotoLibrary Function(Directory folder)? makeLibrary,
  }) async {
    final folder = useFolder();
    final library =
        makeLibrary?.call(folder) ?? PhotoLibrary(folder: () async => folder);
    final app = App._(
      tester,
      folder,
      FakePicker()..lostPhotos = [...lost],
      library,
    );
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    tester.platformDispatcher.platformBrightnessTestValue = brightness;
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        FakeAccessibilityFeatures(
          disableAnimations: reduceMotion,
          accessibleNavigation: screenReader,
        );
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    await tester.runAsync(() async {
      for (var i = 0; i < own; i++) {
        await PhotoLibrary(
          folder: () async => folder,
        ).add(samplePicture(i % 5 + 1), at: DateTime(2026, 5, 20 - i));
      }
    });
    addTearDown(app.gallery.dispose);
    await tester.pumpWidget(ImageViewerApp(gallery: app.gallery));
    await app.files();
    return app;
  }

  /// Lets reading and writing of files finish, then the page settle.
  Future<void> files() async {
    // Every step of a copy needs real time, and a pump to go on.
    for (var i = 0; i < 24; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 8)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  Future<void> tap(Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> openPhoto(int number) =>
      tap(find.bySemanticsLabel(RegExp('^Photo $number, ')));

  List<String> get stored => folder.existsSync()
      ? ([for (final file in folder.listSync()) file.uri.pathSegments.last]
          ..sort())
      : const [];
}
