import 'package:flutter_test/flutter_test.dart';
import 'package:stampfold/main.dart';

void main() {
  testWidgets('StampFold opens to an empty album', (tester) async {
    await tester.pumpWidget(const StampFoldApp());

    expect(find.text('StampFold'), findsOneWidget);
    expect(find.text('Your album is empty.'), findsOneWidget);
  });
}
