import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stampfold/main.dart';
import 'package:stampfold/stamp_preview.dart';

void main() {
  testWidgets('Opens the editor and switches the preview frame', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 660);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const StampFoldApp());
    expect(find.text('StampFold'), findsOneWidget);
    expect(find.text('Tạo tem').hitTestable(), findsOneWidget);

    final preview = find.byWidgetPredicate(
      (widget) =>
          widget is CustomPaint && widget.painter is StampPreviewPainter,
    );
    expect(tester.getSize(preview).aspectRatio, closeTo(.8, .01));

    await tester.tap(find.text('Vuông'));
    await tester.pumpAndSettle();

    expect(tester.getSize(preview).aspectRatio, closeTo(1, .01));
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
}
