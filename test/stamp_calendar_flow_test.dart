import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stampfold/main.dart';
import 'package:stampfold/stamp_archive.dart';
import 'package:stampfold/stamp_calendar.dart';
import 'package:stampfold/stamp_gallery.dart';
import 'package:stampfold/stamp_page_art.dart';
import 'package:stampfold/stamp_storage.dart';

void main() {
  LiveTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('The calendar honors the saved language and opens stamps', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    final dispatcher = tester.binding.platformDispatcher;
    dispatcher.localesTestValue = const [Locale('en')];
    dispatcher.textScaleFactorTestValue = 1.35;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(dispatcher.clearLocalesTestValue);
    addTearDown(dispatcher.clearTextScaleFactorTestValue);

    final temp = Directory.systemTemp.createTempSync('stampfold-flow-');
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (_) async => temp.path);
    addTearDown(() async {
      messenger.setMockMethodCallHandler(channel, null);
      await Hive.close();
      final storage = Directory.fromUri(temp.uri.resolve('stampfold/'));
      if (await storage.exists()) {
        for (final name in [
          'stamp_preferences',
          'stamp_books',
          'archived_stamps',
        ]) {
          await Hive.deleteBoxFromDisk(name, path: storage.path);
        }
        await storage.delete();
      }
      await temp.delete();
    });

    final now = DateTime.now();
    final previousMonth = DateTime(now.year, now.month - 1, 15);
    await tester.runAsync(() async {
      final preferences = await openStampPreferences();
      await preferences.put('language', 'zh');
      final archive = await StampArchive.open();
      final personal = await archive.createBook('Trip');
      final recorder = ui.PictureRecorder();
      ui.Canvas(recorder)
          .drawColor(const ui.Color(0xFF36573F), ui.BlendMode.src);
      final picture = recorder.endRecording();
      final image = await picture.toImage(12, 12);
      final png = (await image.toByteData(format: ui.ImageByteFormat.png))!;
      image.dispose();
      picture.dispose();
      await archive.saveStamp(
        archive.books.first,
        png.buffer.asUint8List(),
        createdAt: now,
      );
      await archive.saveStamp(
        personal,
        png.buffer.asUint8List(),
        createdAt: now,
      );
      await archive.saveStamp(
        personal,
        png.buffer.asUint8List(),
        createdAt: previousMonth,
      );
    });

    await tester.runAsync(() async {
      await tester.pumpWidget(const StampFoldApp());
      await Future<void>.delayed(Duration.zero);
    });
    await tester.pumpAndSettle();
    expect(find.text('制作邮票'), findsOneWidget);
    await tester.tap(find.text('邮票日历'));
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
    final grid = find.byType(StampGridSliver);
    expect(tester.widget<StampGridSliver>(grid).stamps, hasLength(2));

    final calendar = tester.element(find.byType(StampCalendarScreen));
    final labels = MaterialLocalizations.of(calendar);
    await tester.tap(find.byTooltip(labels.previousMonthTooltip));
    await tester.pumpAndSettle();
    await tester.tap(find.text(labels.formatDecimal(previousMonth.day)).first);
    await tester.pumpAndSettle();
    final stamps = tester.widget<StampGridSliver>(grid).stamps;
    expect(stamps.single.createdAt, previousMonth);
    await tester.ensureVisible(find.byKey(ValueKey(stamps.single.id)));
    await tester.tap(find.byKey(ValueKey(stamps.single.id)));
    await tester.pumpAndSettle();
    expect(find.byTooltip('分享 PNG'), findsOneWidget);

    final navigator = Navigator.of(tester.element(find.byTooltip('分享 PNG')));
    navigator.popUntil((route) => route.isFirst);
    await tester.pumpAndSettle();
    await tester.tap(find.text('邮票册'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Trip'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('拼贴页面'));
    await tester.pumpAndSettle();

    final preview = find.byWidgetPredicate(
      (widget) => widget is CustomPaint && widget.painter is StampPagePainter,
    );
    StampPagePainter artwork() =>
        tester.widget<CustomPaint>(preview).painter! as StampPagePainter;
    expect(artwork().images, hasLength(2));
    expect(tester.getSize(preview).aspectRatio, closeTo(stampPageRatio, .02));

    final kraft = find.text('牛皮纸');
    await tester.ensureVisible(kraft);
    await tester.tap(kraft);
    final spotlight = find.text('突出首枚');
    await tester.ensureVisible(spotlight);
    await tester.tap(spotlight);
    await tester.pumpAndSettle();
    expect(artwork().paper, StampPagePaper.kraft);
    expect(artwork().layout, StampPageLayout.spotlight);

    final select = find.text('选择邮票 · 2');
    await tester.ensureVisible(select);
    await tester.tap(select);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ValueKey(stamps.single.id)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('使用所选邮票 · 1'));
    await tester.pumpAndSettle();
    expect(artwork().images, hasLength(1));

    tester.view.physicalSize = const Size(780, 375);
    await tester.pumpAndSettle();
    expect(tester.getSize(preview).aspectRatio, closeTo(stampPageRatio, .02));
    expect(find.text('分享页面 PNG'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
