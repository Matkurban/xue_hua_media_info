import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:xue_hua_media_info_example/main.dart';

void main() {
  testWidgets('renders pick file page and switches to bundled samples', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ExampleApp());
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('btn-pick-image')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('btn-pick-video')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey<String>('btn-pick-any')), findsOneWidget);

    await tester.tap(find.text('内置示例'));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('sample-exif_jpg')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('sample-sample_text_png')),
      findsOneWidget,
    );
  });
}
