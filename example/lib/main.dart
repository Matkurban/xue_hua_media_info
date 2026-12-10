import 'package:material_ui/material_ui.dart';
import 'package:xue_hua_media_info_example/app_theme.dart';
import 'package:xue_hua_media_info_example/pages/media_info_workbench_page.dart';

export 'package:xue_hua_media_info_example/pages/media_info_workbench_page.dart';

void main() {
  runApp(const ExampleApp());
}

/// Comprehensive full-feature example application for `xue_hua_media_info` 2.3.0.
class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'xue_hua_media_info Workbench',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      home: const MediaInfoWorkbenchPage(),
    );
  }
}
