import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:stampfold/stamp_archive.dart';
import 'package:stampfold/stamp_preview.dart';

void main() {
  test('Books and their stamps survive reopening local storage', () async {
    final folder = await Directory.systemTemp.createTemp('stampfold-archive-');
    addTearDown(() async {
      await Hive.close();
      await Hive.deleteBoxFromDisk('books', path: folder.path);
      await Hive.deleteBoxFromDisk('stamps', path: folder.path);
      await folder.delete();
    });

    Future<StampArchive> open() async => StampArchive(
      await Hive.openBox<String>('books', path: folder.path),
      await Hive.openLazyBox<Uint8List>('stamps', path: folder.path),
    );

    var archive = await open();
    final book = await archive.createBook('  Weekend  ');
    final everyday = archive.books.first;
    final png = Uint8List.fromList([13, 34, 55, 89]);
    final morning = DateTime(2025, 9, 18, 8);
    final evening = DateTime(2025, 9, 18, 21);
    await archive.saveStamp(everyday, png, createdAt: morning);
    await archive.saveStamp(book, png, createdAt: evening);
    await archive.saveStamp(book, png);
    await Hive.close();

    archive = await open();
    expect(archive.books.last.name, 'Weekend');
    expect(archive.stampsIn(archive.books.first).single.createdAt, morning);
    final byDay = archive.stampsByDay();
    expect(byDay[DateTime(2025, 9, 18)]!.map((stamp) => stamp.createdAt), [
      evening,
      morning,
    ]);
    final stamps = archive.stampsIn(archive.books.last);
    expect(stamps, hasLength(2));
    final stamp = stamps.firstWhere((stamp) => stamp.createdAt == evening);
    expect(await archive.readStamp(stamp), png);
    await archive.removeStamp(stamp);
    expect(archive.stampsIn(book), hasLength(1));
    expect(archive.stampsByDay()[DateTime(2025, 9, 18)], hasLength(1));
  });

  test(
    'Rendered ticket preserves the photo and its transparent notch',
    () async {
      final recorder = ui.PictureRecorder();
      ui.Canvas(recorder)
          .drawColor(const ui.Color(0xFFCC2211), ui.BlendMode.src);
      final original = recorder.endRecording();
      final photo = await original.toImage(8, 8);
      addTearDown(original.dispose);
      addTearDown(photo.dispose);

      final png = await renderStamp(
        image: photo,
        frame: StampFrame.ticket,
        focus: const ui.Offset(.5, .5),
        zoom: minimumZoom,
      );
      final codec = await ui.instantiateImageCodec(png);
      addTearDown(codec.dispose);
      final stamp = (await codec.getNextFrame()).image;
      addTearDown(stamp.dispose);
      expect(stamp.width, 1080);
      expect(stamp.height, 675);
      final data = (await stamp.toByteData())!;
      final midRow = (stamp.height ~/ 2) * stamp.width;
      expect(data.getUint8(midRow * 4 + 3), 0);
      expect(data.getUint32((midRow + stamp.width ~/ 2) * 4), 0xCC2211FF);
    },
  );
}
