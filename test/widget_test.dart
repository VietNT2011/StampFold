import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stampfold/main.dart';
import 'package:stampfold/stamp_preview.dart';

void main() {
  for (final size in [
    const Size(320, 568),
    const Size(360, 640),
    const Size(390, 660),
    const Size(780, 375),
  ]) {
    final english = size.width == 390;
    testWidgets('Keeps camera controls visible at ${size.width.toInt()} px', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      if (size.width == 320) {
        tester.binding.platformDispatcher.textScaleFactorTestValue = 1.35;
        addTearDown(
          tester.binding.platformDispatcher.clearTextScaleFactorTestValue,
        );
      }
      tester.binding.platformDispatcher.localesTestValue = [
        english ? const Locale('en') : const Locale('vi'),
      ];
      addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);

      const cameraChannel = MethodChannel('plugins.flutter.io/camera');
      final messenger = tester.binding.defaultBinaryMessenger;
      var cameraChecks = 0;
      messenger.setMockMethodCallHandler(cameraChannel, (call) async {
        expect(call.method, 'availableCameras');
        cameraChecks++;
        return [];
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(cameraChannel, null),
      );

      await tester.pumpWidget(const StampFoldApp());
      expect(find.text('StampFold'), findsOneWidget);
      expect(cameraChecks, 0);
      await tester.tap(find.text(english ? 'Create a stamp' : 'Tạo tem'));
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(cameraChecks, greaterThan(0));
      expect(find.text('StampFold').hitTestable(), findsNothing);
      expect(
        find.byTooltip(english ? 'Take photo' : 'Chụp ảnh').hitTestable(),
        findsOneWidget,
      );
      final pickPhoto = find
          .text(english ? 'Gallery' : 'Thư viện')
          .hitTestable();
      expect(pickPhoto, findsOneWidget);
      expect(
        find.text(english ? 'No camera available.' : 'Không tìm thấy camera.'),
        findsOneWidget,
      );

      final preview = find.byWidgetPredicate(
        (widget) =>
            widget is CustomPaint &&
            widget.painter is StampPreviewPainter &&
            widget.size.shortestSide > 40,
      );
      expect(tester.getSize(preview).aspectRatio, closeTo(.8, .01));
      if (size.width < 650) {
        expect(
          tester.getCenter(pickPhoto).dy,
          greaterThan(tester.getBottomLeft(preview).dy),
        );
      }

      await tester.tap(find.text(english ? 'Square' : 'Vuông'));
      await tester.pump();

      expect(tester.getSize(preview).aspectRatio, closeTo(1, .01));
      if (english) {
        await tester.drag(
          find.byKey(const PageStorageKey('stamp-frames')),
          const Offset(-350, 0),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Postcard').hitTestable());
        await tester.pump();
        expect(tester.getSize(preview).aspectRatio, closeTo(1.5, .01));
      }
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
  }
}
