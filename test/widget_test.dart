import 'package:flutter_test/flutter_test.dart';
import 'package:smart_whiteboard_app2/main.dart';

void main() {
  testWidgets('shows image selection and analysis controls', (tester) async {
    await tester.pumpWidget(const SmartWhiteboardApp());

    expect(find.text('لم يتم اختيار صورة'), findsOneWidget);
    expect(find.text('مفتاح Gemini API'), findsOneWidget);
    expect(find.text('تحليل الصورة'), findsOneWidget);
  });

  testWidgets('asks for an image before analyzing', (tester) async {
    await tester.pumpWidget(const SmartWhiteboardApp());
    await tester.tap(find.text('تحليل الصورة'));
    await tester.pump();

    expect(find.text('اختر صورة للسبورة أولاً.'), findsOneWidget);
  });
}
