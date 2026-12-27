import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image_viewer_app/features/gallery/data/photo_library.dart';

import 'helpers/open_gallery.dart';

void main() {
  late Directory folder;
  late PhotoLibrary library;
  setUp(() {
    folder = useFolder();
    library = PhotoLibrary(folder: () async => folder);
  });

  File inFolder(String name) =>
      File('${folder.path}${Platform.pathSeparator}$name');

  test('is empty before the first photo', () async {
    expect(await library.load(), isEmpty);
  });

  test('keeps a copy, and leaves the original alone', () async {
    final photo = await library.add(samplePicture(), at: DateTime(2026, 5, 9));

    expect(samplePicture().existsSync(), isTrue);
    expect(photo.file.parent.path, folder.path);
    expect(photo.file.readAsBytesSync(), samplePicture().readAsBytesSync());
    expect(photo.addedAt, DateTime(2026, 5, 9));
    expect(photo.file.path, endsWith('.jpg'));

    final again = await PhotoLibrary(folder: () async => folder).load();
    expect(again.single.id, photo.id);
    expect(again.single.addedAt, photo.addedAt);
  });

  test('shows the latest first', () async {
    final old = await library.add(samplePicture(), at: DateTime(2026));
    final middle = await library.add(samplePicture(2), at: DateTime(2026, 2));
    final now = await library.add(samplePicture(3), at: DateTime(2026, 5));

    final ids = [for (final photo in await library.load()) photo.id];
    expect(ids, [now.id, middle.id, old.id]);
  });

  test('a photo that is gone is not half added', () async {
    await expectLater(
      library.add(File('${folder.path}/nothing.jpg'), at: DateTime(2026)),
      throwsA(isA<FileSystemException>()),
    );
    expect(folder.listSync(), isEmpty);

    // Copied, but the name is taken by something else.
    final at = DateTime(2026);
    final name = '${at.microsecondsSinceEpoch}.jpg';
    Directory(inFolder(name).path).createSync();
    await expectLater(
      library.add(samplePicture(), at: at),
      throwsA(isA<FileSystemException>()),
    );
    expect(folder.listSync().whereType<File>(), isEmpty);
  });

  test('clears copies and removals that were not finished', () async {
    final photo = await library.add(samplePicture(), at: DateTime(2026));
    final removed = await library.add(samplePicture(), at: DateTime(2026, 2));
    await library.remove(removed);
    inFolder('1767218400000000.jpg.part').writeAsStringSync('half');

    expect([for (final p in await library.load()) p.id], [photo.id]);
    expect(folder.listSync(), hasLength(1));
  });

  test('never touches a file that it did not write', () async {
    await library.add(samplePicture(), at: DateTime(2026));
    inFolder('notes.txt').writeAsStringSync('mine');

    expect(await library.load(), hasLength(1));
    expect(inFolder('notes.txt').readAsStringSync(), 'mine');
  });

  test('a removed photo can be put back', () async {
    final photo = await library.add(samplePicture(), at: DateTime(2026));
    final removed = await library.remove(photo);
    final back = await library.putBack(removed);

    expect(back.id, photo.id);
    expect(back.file.readAsBytesSync(), samplePicture().readAsBytesSync());
  });

  test('forgets a removed photo for good', () async {
    final photo = await library.add(samplePicture(), at: DateTime(2026));
    final removed = await library.remove(photo);
    await library.forget(removed);
    await library.forget(removed);
    expect(folder.listSync(), isEmpty);
  });
}
