import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_viewer_app/features/gallery/presentation/screens/gallery_screen.dart';
import 'package:image_viewer_app/features/gallery/presentation/screens/viewer_screen.dart';
import 'package:image_viewer_app/features/gallery/presentation/widgets/thumbnail_strip.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/open_gallery.dart';

void main() {
  final pages = find.byType(PageView);
  Finder position(String text) => find.text(text);

  /// True when the bars can be seen and used.
  bool barsShown(WidgetTester tester) =>
      find.byTooltip('Next photo').hitTestable().evaluate().isNotEmpty;

  Future<void> doubleTap(WidgetTester tester) async {
    final centre = tester.getCenter(pages);
    await tester.tapAt(centre);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tapAt(centre);
    await tester.pumpAndSettle();
  }

  /// Longer than the time in which a second tap would make a double tap.
  Future<void> tapPhoto(WidgetTester tester) async {
    await tester.tapAt(tester.getCenter(pages));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
  }

  testWidgets('opens the photo that was tapped', (tester) async {
    final app = await App.open(tester);
    await app.openPhoto(3);
    expect(position('3 of 5'), findsOneWidget);
    expect(find.text('Boy in a teal sweater'), findsOneWidget);
  });

  testWidgets('previous and next stop at the ends', (tester) async {
    final app = await App.open(tester);
    await app.openPhoto(1);
    VoidCallback? action(String tooltip) => tester
        .widget<IconButton>(
          find.ancestor(
            of: find.byTooltip(tooltip),
            matching: find.byType(IconButton),
          ),
        )
        .onPressed;
    expect(action('Previous photo'), isNull);

    for (var i = 0; i < 4; i++) {
      await app.tap(find.byTooltip('Next photo'));
    }
    expect(position('5 of 5'), findsOneWidget);
    expect(action('Next photo'), isNull);
    expect(action('Previous photo'), isNotNull);
  });

  testWidgets('works with a keyboard', (tester) async {
    final app = await App.open(tester);
    await app.openPhoto(1);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(position('2 of 5'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(ViewerScreen), findsNothing);
  });

  testWidgets('a zoomed photo can be dragged without changing the page', (
    tester,
  ) async {
    final app = await App.open(tester);
    await app.openPhoto(1);

    await doubleTap(tester);
    await tester.drag(pages, const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(position('1 of 5'), findsOneWidget);
    // Nor does it close the viewer.
    await tester.drag(pages, const Offset(0, 500));
    await tester.pumpAndSettle();
    expect(find.byType(ViewerScreen), findsOneWidget);

    await doubleTap(tester);
    await tester.drag(pages, const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(position('2 of 5'), findsOneWidget);
  });

  testWidgets('a tap hides everything but the photo, and shows it again', (
    tester,
  ) async {
    final app = await App.open(tester);
    await app.openPhoto(1);
    expect(barsShown(tester), isTrue);

    await tapPhoto(tester);
    expect(barsShown(tester), isFalse);
    expect(find.byTooltip('Back').hitTestable(), findsNothing);
    await tapPhoto(tester);
    expect(barsShown(tester), isTrue);
  });

  testWidgets('the bars stay for a screen reader', (tester) async {
    final app = await App.open(tester, screenReader: true);
    await app.openPhoto(1);
    await tapPhoto(tester);
    expect(barsShown(tester), isTrue);
  });

  testWidgets('pulling the photo down goes back, a small pull does not', (
    tester,
  ) async {
    final app = await App.open(tester);
    await app.openPhoto(2);

    await tester.timedDrag(
      pages,
      const Offset(0, 60),
      const Duration(milliseconds: 500),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ViewerScreen), findsOneWidget);
    expect(barsShown(tester), isTrue);

    await tester.timedDrag(
      pages,
      const Offset(0, 260),
      const Duration(milliseconds: 500),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ViewerScreen), findsNothing);
    expect(find.byType(GalleryScreen), findsOneWidget);
  });

  group('slideshow', () {
    Future<App> start(WidgetTester tester, {bool reduceMotion = false}) async {
      final app = await App.open(tester, reduceMotion: reduceMotion);
      await app.tap(find.byTooltip('Start slideshow'));
      return app;
    }

    Future<void> wait(WidgetTester tester, [int slides = 1]) async {
      for (var i = 0; i < slides; i++) {
        await tester.pump(ViewerScreen.slideTime);
        await tester.pumpAndSettle();
      }
    }

    testWidgets('goes through all photos and begins again', (tester) async {
      await start(tester);
      expect(barsShown(tester), isFalse);
      expect(position('1 of 5'), findsOneWidget);
      await wait(tester);
      expect(position('2 of 5'), findsOneWidget);
      await wait(tester, 4);
      expect(position('1 of 5'), findsOneWidget);
    });

    testWidgets('stops with a tap', (tester) async {
      await start(tester, reduceMotion: true);
      await wait(tester);
      await tapPhoto(tester);
      expect(barsShown(tester), isTrue);
      await wait(tester, 3);
      expect(position('2 of 5'), findsOneWidget);
    });

    testWidgets('stops when a photo is zoomed in', (tester) async {
      await start(tester);
      await doubleTap(tester);
      await wait(tester, 2);
      expect(position('1 of 5'), findsOneWidget);
    });

    testWidgets('stops when the app is left', (tester) async {
      await start(tester);
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await wait(tester, 2);
      expect(position('1 of 5'), findsOneWidget);
    });

    testWidgets('gives a photo its full time after a swipe', (tester) async {
      await start(tester);
      await tester.pump(const Duration(seconds: 3));
      await tester.fling(pages, const Offset(-300, 0), 1200);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(position('2 of 5'), findsOneWidget);
    });

    testWidgets('keeps the screen on only while it runs', (tester) async {
      final calls = <bool>[];
      tester.binding.defaultBinaryMessenger.setMockMessageHandler(
        'dev.flutter.pigeon.wakelock_plus_platform_interface.WakelockPlusApi.toggle',
        (message) async {
          // The message ends with the value: 1 is true and 2 is false.
          calls.add(message!.getUint8(message.lengthInBytes - 1) == 1);
          return const StandardMessageCodec().encodeMessage(<Object?>[null]);
        },
      );
      await start(tester);
      expect(calls, [true]);
      await tapPhoto(tester);
      expect(calls, [true, false]);
    });
  });

  group('removing', () {
    testWidgets('only own photos can be removed', (tester) async {
      final app = await App.open(tester, own: 1);
      await app.openPhoto(2);
      expect(find.byTooltip('Remove from the app'), findsNothing);
      await app.tap(find.byTooltip('Previous photo'));
      expect(find.byTooltip('Remove from the app'), findsOneWidget);
    });

    testWidgets('undo brings the photo back to its place', (tester) async {
      final app = await App.open(tester, own: 3);
      final before = app.stored;
      await app.openPhoto(2);
      await tester.tap(find.byTooltip('Remove from the app'));
      await app.files();
      expect(position('2 of 7'), findsOneWidget);

      await app.tap(find.byTooltip('Next photo'));
      // The gallery below shows the message too.
      await tester.tap(find.text('Undo').hitTestable());
      await app.files();
      expect(position('2 of 8'), findsOneWidget);
      expect(app.stored, before);
    });

    testWidgets('undo brings back all that were removed in a row', (
      tester,
    ) async {
      final app = await App.open(tester, own: 4);
      final before = app.stored;
      await app.openPhoto(2);
      final remove = find.byTooltip('Remove from the app');
      // Two taps on the first one take out only that one.
      await tester.tap(remove);
      await tester.tap(remove);
      await app.files();
      expect(position('2 of 8'), findsOneWidget);

      await tester.tap(remove);
      await app.files();
      expect(position('2 of 7'), findsOneWidget);
      expect(
        find.text('2 photos removed from the app').hitTestable(),
        findsOneWidget,
      );
      await tester.tap(find.text('Undo').hitTestable());
      await app.files();
      expect(app.stored, before);
      expect(position('3 of 9'), findsOneWidget);
    });

    testWidgets('a double tap removes one photo and reports nothing else', (
      tester,
    ) async {
      final app = await App.open(tester, own: 2);
      await app.openPhoto(1);
      final remove = find.byTooltip('Remove from the app');
      await tester.tap(remove);
      await tester.tap(remove);
      await app.files();
      expect(position('1 of 6'), findsOneWidget);

      await tester.pump(const Duration(seconds: 7));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('leaves nothing behind of the photo that was zoomed', (
      tester,
    ) async {
      final app = await App.open(tester, own: 3);
      await app.openPhoto(2);
      await tester.tap(find.byTooltip('Remove from the app'));
      await app.files();
      await doubleTap(tester);
      await tester.tap(find.text('Undo').hitTestable());
      await app.files();
      expect(position('2 of 8'), findsOneWidget);
      // The photo that is back is not zoomed in, so it can be swiped.
      await tester.drag(pages, const Offset(-500, 0));
      await tester.pumpAndSettle();
      expect(position('3 of 8'), findsOneWidget);
    });

    testWidgets('a screen reader user has all the time for undo', (
      tester,
    ) async {
      final app = await App.open(tester, own: 1, screenReader: true);
      await app.openPhoto(1);
      await tester.tap(find.byTooltip('Remove from the app'));
      await app.files();
      await tester.pump(const Duration(minutes: 5));
      await tester.pumpAndSettle();
      expect(find.text('Undo').hitTestable(), findsOneWidget);
    });

    testWidgets('without undo the copy is deleted', (tester) async {
      final app = await App.open(tester, own: 2);
      await app.openPhoto(1);
      await tester.tap(find.byTooltip('Remove from the app'));
      await app.files();
      expect(app.stored, hasLength(2));

      await tester.pump(const Duration(seconds: 7));
      await tester.pumpAndSettle();
      await app.files();
      expect(find.text('Undo'), findsNothing);
      expect(app.stored, hasLength(1));
      expect(app.stored.single, endsWith('.jpg'));
    });

    testWidgets('undo works after going back to the gallery', (tester) async {
      final app = await App.open(tester, own: 1);
      await app.openPhoto(1);
      await tester.tap(find.byTooltip('Remove from the app'));
      await app.files();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Your photos'), findsNothing);

      await tester.tap(find.text('Undo'));
      await app.files();
      expect(find.text('Your photos'), findsOneWidget);
    });

    testWidgets('says so when the photo cannot be removed', (tester) async {
      final app = await App.open(tester, own: 1);
      await app.openPhoto(1);
      app.folder.deleteSync(recursive: true);
      await tester.tap(find.byTooltip('Remove from the app'));
      await app.files();
      expect(
        find.text('The photo could not be removed.').hitTestable(),
        findsOneWidget,
      );
    });
  });

  testWidgets('two fingers zoom and never close the viewer', (tester) async {
    final app = await App.open(tester);
    await app.openPhoto(1);
    final centre = tester.getCenter(pages);
    // The thumb rests while the other finger moves up.
    final thumb = await tester.startGesture(centre + const Offset(-20, 60));
    final finger = await tester.startGesture(centre + const Offset(20, -20));
    for (var i = 0; i < 12; i++) {
      await finger.moveBy(const Offset(0, -20));
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(barsShown(tester), isTrue);
    await finger.up();
    await thumb.up();
    await tester.pumpAndSettle();
    expect(find.byType(ViewerScreen), findsOneWidget);
    // It is zoomed in now, so a swipe stays on the photo.
    await tester.drag(pages, const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(position('1 of 5'), findsOneWidget);
  });

  testWidgets('a second finger takes back a pull', (tester) async {
    final app = await App.open(tester);
    await app.openPhoto(1);
    final centre = tester.getCenter(pages);
    final first = await tester.startGesture(centre);
    for (var i = 0; i < 20; i++) {
      await first.moveBy(const Offset(0, 10));
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(barsShown(tester), isFalse);
    final second = await tester.startGesture(centre + const Offset(80, 0));
    await second.moveBy(const Offset(2, 0));
    await tester.pump(const Duration(milliseconds: 16));
    await second.up();
    await first.up();
    await tester.pumpAndSettle();
    expect(find.byType(ViewerScreen), findsOneWidget);
    expect(barsShown(tester), isTrue);
  });

  testWidgets('the photo on screen stays while others are added', (
    tester,
  ) async {
    final app = await App.open(tester, own: 1);
    await app.openPhoto(3);
    expect(find.text('Man in a green hoodie'), findsOneWidget);
    await doubleTap(tester);

    app.picker.chosen = [samplePicture(4), samplePicture(5)];
    final adding = app.gallery.add();
    await app.files();
    await adding;
    expect(position('5 of 8'), findsOneWidget);
    expect(find.text('Man in a green hoodie'), findsOneWidget);
    await tester.drag(pages, const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(position('6 of 8'), findsOneWidget);
  });

  testWidgets('no photo is decoded at its full size', (tester) async {
    final app = await App.open(tester, own: 1);
    await app.openPhoto(1);
    for (final image in tester.widgetList<Image>(
      find.byType(Image, skipOffstage: false),
    )) {
      expect(image.image, isA<ResizeImage>());
    }
  });

  testWidgets('the current thumbnail is scrolled into view', (tester) async {
    final app = await App.open(tester, own: 12, size: const Size(320, 640));
    await app.openPhoto(1);
    final last = find.descendant(
      of: find.byType(ThumbnailStrip),
      matching: find.bySemanticsLabel('Show photo 12'),
    );
    expect(last.hitTestable(), findsNothing);
    for (var i = 0; i < 11; i++) {
      await app.tap(find.byTooltip('Next photo'));
    }
    expect(tester.getRect(last).right, lessThanOrEqualTo(320));
    expect(tester.getRect(last).left, greaterThanOrEqualTo(0));
    await app.tap(
      find.descendant(
        of: find.byType(ThumbnailStrip),
        matching: find.bySemanticsLabel('Show photo 11'),
      ),
    );
    expect(position('11 of 17'), findsOneWidget);
  });
}
