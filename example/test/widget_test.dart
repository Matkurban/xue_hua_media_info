import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:xue_hua_media_info_example/main.dart';

void main() {
  testWidgets('renders the media info workbench and sample presets', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ExampleApp());
    expect(find.text('xue_hua_media_info Workbench'), findsOneWidget);
    expect(find.text('Samples & Inspector'), findsOneWidget);
    expect(find.text('Motion Photo Lab'), findsOneWidget);
    expect(find.text('Custom & Errors'), findsOneWidget);
    expect(find.text('Batch Matrix & Logs'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('sample-exif_jpg')), findsOneWidget);
    await tester.pump();
  });
}
