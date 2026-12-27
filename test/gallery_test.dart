import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_viewer_app/features/gallery/data/photo.dart';
import 'package:image_viewer_app/features/gallery/data/photo_library.dart';
import 'package:image_viewer_app/features/gallery/presentation/widgets/gallery_tile.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/open_gallery.dart';

class _BrokenLibrary extends PhotoLibrary {
  _BrokenLibrary(Directory folder) : super(folder: () async => folder);
  bool broken = true;

  @override
  Future<List<OwnPhoto>> load() async =>
      broken ? throw const FileSystemException('no') : await super.load();
}

void main() {
  testWidgets('a new gallery shows the samples and offers to add photos', (
    tester,
  ) async {
    await App.open(tester);
    expect(find.text('Samples'), findsOneWidget);
    expect(find.text('Your photos'), findsNothing);
    expect(find.byType(GalleryTile), findsNWidgets(5));
    expect(find.text('Add photos'), findsOneWidget);
  });

  testWidgets('added photos come first and stay after a restart', (
    tester,
  ) async {
    final app = await App.open(tester);
    app.picker.chosen = [samplePicture(2), samplePicture(3)];
    await tester.tap(find.text('Add photos'));
    await app.files();

    expect(find.text('Your photos'), findsOneWidget);
    expect(find.byType(GalleryTile), findsNWidgets(7));
    expect(app.stored, hasLength(2));
    expect(
      tester.widget<GalleryTile>(find.byType(GalleryTile).first).photo,
      isA<OwnPhoto>(),
    );
    // The way to add more is still there.
    expect(find.text('Add photos'), findsOneWidget);

    final again = await tester.runAsync(
      () => PhotoLibrary(folder: () async => app.folder).load(),
    );
    expect(again, hasLength(2));
  });

  testWidgets('closing the picker changes nothing', (tester) async {
    final app = await App.open(tester);
    await tester.tap(find.text('Add photos'));
    await app.files();
    expect(find.byType(GalleryTile), findsNWidgets(5));
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('a second tap does not open a second picker', (tester) async {
    final app = await App.open(tester);
    app.picker
      ..chosen = [samplePicture()]
      ..closing = Completer<void>();
    await tester.tap(find.text('Add photos'));
    await tester.pump();
    expect(find.text('Adding…'), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );

    // Nor does anything else that asks for photos in the meantime.
    expect(await app.gallery.add(), 0);
    app.picker.closing!.complete();
    await app.files();
    expect(app.stored, hasLength(1));
  });

  testWidgets('says how many photos could not be added, and adds the rest', (
    tester,
  ) async {
    final app = await App.open(tester);
    app.picker.chosen = [File('nothing.jpg'), samplePicture()];
    await tester.tap(find.text('Add photos'));
    await app.files();

    expect(find.text('One photo could not be added.'), findsOneWidget);
    expect(app.stored, hasLength(1));
  });

  testWidgets('says so when the picker does not open', (tester) async {
    final app = await App.open(tester);
    app.picker.failure = PlatformException(code: 'x');
    await tester.tap(find.text('Add photos'));
    await app.files();

    expect(
      find.text('The photos could not be added. Please try again.'),
      findsOneWidget,
    );
    expect(find.text('Add photos'), findsOneWidget);
  });

  testWidgets('photos chosen while Android closed the app are not lost', (
    tester,
  ) async {
    final app = await App.open(tester, lost: [samplePicture(4)]);
    expect(find.text('Your photos'), findsOneWidget);
    expect(app.stored, hasLength(1));
  });

  testWidgets('nor when they are ready only after the start', (tester) async {
    final app = await App.open(tester);
    app.picker.lostPhotos = [samplePicture(4)];
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await app.files();
    expect(app.stored, hasLength(1));

    // Or when the picker is opened again first.
    app.picker
      ..lostPhotos = [samplePicture(2)]
      ..chosen = [samplePicture(3)];
    await tester.tap(find.text('Add photos'));
    await app.files();
    expect(app.stored, hasLength(3));
  });

  testWidgets('the temporary copies of the picker are cleared away', (
    tester,
  ) async {
    final app = await App.open(tester);
    final copy = File('${app.folder.parent.path}/chosen.jpg')
      ..writeAsBytesSync(samplePicture().readAsBytesSync());
    app.picker
      ..handsOverCopies = true
      ..chosen = [copy, File('nothing.jpg')];
    await tester.tap(find.text('Add photos'));
    await app.files();
    expect(app.stored, hasLength(1));
    expect(copy.existsSync(), isFalse);
  });

  testWidgets('photos of one choice keep their order', (tester) async {
    final app = await App.open(tester);
    app.picker.chosen = [for (var i = 1; i <= 5; i++) samplePicture(i)];
    await tester.tap(find.text('Add photos'));
    await app.files();
    expect(
      [for (final photo in app.gallery.own) photo.file.lengthSync()],
      [for (var i = 1; i <= 5; i++) samplePicture(i).lengthSync()],
    );
  });

  testWidgets('photos that cannot be opened are not called gone', (
    tester,
  ) async {
    late _BrokenLibrary library;
    final app = await App.open(
      tester,
      own: 2,
      makeLibrary: (folder) => library = _BrokenLibrary(folder),
    );
    expect(find.textContaining('They are still on this phone'), findsOneWidget);
    expect(find.text('Add photos'), findsNothing);

    library.broken = false;
    await tester.tap(find.text('Try again'));
    await app.files();
    expect(find.byType(GalleryTile), findsNWidgets(7));
  });

  testWidgets('shows more columns on a wide screen', (tester) async {
    int columns() {
      final tops = [
        for (final tile in find.byType(GalleryTile).evaluate())
          tester.getTopLeft(find.byWidget(tile.widget)).dy,
      ];
      return tops.where((top) => top == tops.first).length;
    }

    await App.open(tester);
    expect(columns(), 3);
    tester.view.physicalSize = const Size(1024, 768);
    await tester.pump();
    expect(columns(), 5);
  });

  testWidgets('a touch and the focus can be seen on a tile', (tester) async {
    await App.open(tester);
    // The ink is painted above the picture, not under it.
    final stack = tester.widget<Stack>(
      find
          .descendant(
            of: find.byType(GalleryTile).first,
            matching: find.byType(Stack),
          )
          .first,
    );
    expect(stack.children.last, isA<Material>());
  });
}
