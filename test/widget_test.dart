import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:image_viewer_app/features/gallery/presentation/widgets/gallery_tile.dart';
import 'package:image_viewer_app/main.dart';

void main() {
  testWidgets('shows the gallery screen', (WidgetTester tester) async {
    await tester.pumpWidget(const ImageViewerApp());

    expect(find.text('Gallery'), findsOneWidget);
    expect(find.byIcon(Icons.slideshow_rounded), findsOneWidget);
    expect(find.byType(GridView), findsOneWidget);
  });

  testWidgets('opens the swipe viewer from the app bar', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ImageViewerApp());

    await tester.tap(find.byIcon(Icons.slideshow_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Image 1'), findsOneWidget);
    expect(find.text('1 / 5'), findsOneWidget);
    expect(find.byIcon(Icons.chevron_left_rounded), findsOneWidget);
    expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);
  });

  Future<void> openViewer(WidgetTester tester) async {
    await tester.pumpWidget(const ImageViewerApp());
    await tester.tap(find.byIcon(Icons.slideshow_rounded));
    await tester.pumpAndSettle();
  }

  VoidCallback? action(WidgetTester tester, IconData icon) => tester
      .widget<IconButton>(find.widgetWithIcon(IconButton, icon))
      .onPressed;

  testWidgets('previous and next stop at the ends', (tester) async {
    await openViewer(tester);
    expect(action(tester, Icons.chevron_left_rounded), isNull);

    for (var i = 0; i < 4; i++) {
      await tester.tap(find.byTooltip('Next'));
      await tester.pumpAndSettle();
    }

    expect(find.text('5 / 5'), findsOneWidget);
    expect(action(tester, Icons.chevron_right_rounded), isNull);
    expect(action(tester, Icons.chevron_left_rounded), isNotNull);
  });

  testWidgets('a zoomed image can be dragged without changing the page', (
    tester,
  ) async {
    await openViewer(tester);
    final centre = tester.getCenter(find.byType(PageView));

    Future<void> doubleTap() async {
      await tester.tapAt(centre);
      await tester.pump(const Duration(milliseconds: 60));
      await tester.tapAt(centre);
      await tester.pumpAndSettle();
    }

    await doubleTap();
    await tester.drag(find.byType(PageView), const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(find.text('1 / 5'), findsOneWidget);

    await doubleTap();
    await tester.drag(find.byType(PageView), const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(find.text('2 / 5'), findsOneWidget);
  });

  testWidgets('the current thumbnail is scrolled into view', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await openViewer(tester);

    final last = find.byWidgetPredicate(
      (widget) =>
          widget is Semantics && widget.properties.label == 'Show image 5',
    );
    expect(last.hitTestable(), findsNothing);
    await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byTooltip('Next'));
      await tester.pumpAndSettle();
    }
    expect(tester.getRect(last).right, lessThanOrEqualTo(320));
  });

  testWidgets('shows more columns on a wide screen', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    int columns() {
      final top = tester.getTopLeft(find.byType(GalleryTile).first).dy;
      return find
          .byType(GalleryTile)
          .evaluate()
          .where((e) => tester.getTopLeft(find.byWidget(e.widget)).dy == top)
          .length;
    }

    tester.view.physicalSize = const Size(360, 640);
    await tester.pumpWidget(const ImageViewerApp());
    expect(columns(), 2);

    tester.view.physicalSize = const Size(1024, 768);
    await tester.pump();
    expect(columns(), 4);
  });

  testWidgets('the viewer fits a phone in landscape', (tester) async {
    tester.view.physicalSize = const Size(640, 320);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await openViewer(tester);
    expect(tester.takeException(), isNull);
  });
}
