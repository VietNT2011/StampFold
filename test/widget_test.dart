import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stampfold/main.dart';
import 'package:stampfold/stamp_preview.dart';

void main() {
  for (final size in [const Size(360, 640), const Size(390, 660)]) {
    final english = size.width == 390;
    testWidgets(
      'Keeps the toolbar visible and switches frames at ${size.width.toInt()} px',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        tester.binding.platformDispatcher.localesTestValue = [
          english ? const Locale('en') : const Locale('vi'),
        ];
        addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);

        await tester.pumpWidget(const StampFoldApp());
        expect(find.text('StampFold'), findsOneWidget);
        final pickPhoto = find
            .text(english ? 'Choose photo' : 'Chọn ảnh')
            .hitTestable();
        expect(pickPhoto, findsOneWidget);

        final preview = find.byWidgetPredicate(
          (widget) =>
              widget is CustomPaint && widget.painter is StampPreviewPainter,
        );
        expect(tester.getSize(preview).aspectRatio, closeTo(.8, .01));
        expect(
          tester.getCenter(pickPhoto).dy,
          greaterThan(tester.getBottomLeft(preview).dy),
        );

        await tester.tap(find.text(english ? 'Square' : 'Vuông'));
        await tester.pumpAndSettle();

        expect(tester.getSize(preview).aspectRatio, closeTo(1, .01));
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );
  }
}
