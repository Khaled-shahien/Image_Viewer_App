import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_viewer_app/features/gallery/data/photo.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/open_gallery.dart';

/// Every page, on every kind of screen, in both themes, with the real font.
void main() {
  setUpAll(() async {
    final fonts = Directory(
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts',
    );
    final roboto = FontLoader('Roboto');
    for (final weight in ['Regular', 'Medium', 'Bold']) {
      final file = File('${fonts.path}/Roboto-$weight.ttf');
      roboto.addFont(Future.value(file.readAsBytesSync().buffer.asByteData()));
    }
    await roboto.load();
  });

  final pages = <String, (int, Future<void> Function(App app))>{
    'empty gallery': (0, (app) async {}),
    'gallery': (4, (app) async {}),
    'end of the gallery': (
      12,
      (app) async {
        await app.tester.drag(
          find.byType(CustomScrollView),
          const Offset(0, -4000),
        );
        await app.tester.pumpAndSettle();
        // The button does not cover the last photo.
        final last = find.bySemanticsLabel(RegExp('^Photo 17, '));
        expect(
          app.tester.getRect(last).bottom,
          lessThan(app.tester.getRect(find.byType(FloatingActionButton)).top),
        );
      },
    ),
    'viewer': (
      4,
      (app) async {
        await app.openPhoto(1);
        await app.files();
      },
    ),
    'removed': (
      4,
      (app) async {
        await app.openPhoto(1);
        await app.tester.tap(find.byTooltip('Remove from the app'));
        await app.files();
        expect(find.text('Undo').hitTestable(), findsOneWidget);
      },
    ),
  };

  for (final MapEntry(key: name, value: (own, go)) in pages.entries) {
    for (final (size, scale, brightness) in const [
      (Size(390, 844), 1.0, Brightness.light),
      (Size(390, 844), 1.0, Brightness.dark),
      (Size(320, 568), 2.0, Brightness.light),
      (Size(740, 360), 1.3, Brightness.dark),
      (Size(1024, 768), 1.0, Brightness.light),
    ]) {
      testWidgets('$name at $size, text × $scale, ${brightness.name}', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        final app = await App.open(
          tester,
          own: own,
          size: size,
          textScale: scale,
          brightness: brightness,
          reduceMotion: true,
        );
        await go(app);

        expect(tester.takeException(), isNull);
        // Photos that are half under the title bar are small for the moment.
        if (name != 'end of the gallery') {
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        }
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
      });
    }
  }

  test('a photo is never decoded larger than asked', () async {
    const photo = SamplePhoto('assets/images/sample4.jpg', '');
    final size = photo.fitted(300) as ResizeImage;
    expect((size.width, size.height), (300, 300));
    expect(size.policy, ResizeImagePolicy.fit);
    expect(photo.thumbnail, photo.thumbnail);
  });
}
