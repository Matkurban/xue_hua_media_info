import 'package:material_ui/material_ui.dart';

import '../controllers/media_info_workbench_controller.dart';
import '../tabs/batch_matrix_tab.dart';
import '../tabs/custom_and_errors_tab.dart';
import '../tabs/motion_photo_tab.dart';
import '../tabs/samples_inspector_tab.dart';
import '../widgets/status_banner.dart';

/// Main 4-tab workbench page for `xue_hua_media_info`.
///
/// Uses [MediaInfoWorkbenchController] and `signals_flutter` [SignalBuilder]
/// for surgical widget rebuilds without `setState`, and wraps the body in
/// [SelectionArea] so all metadata values and logs remain copyable without
/// triggering macOS `SelectableText` accessibility crashes.
class MediaInfoWorkbenchPage extends StatefulWidget {
  const MediaInfoWorkbenchPage({super.key});

  @override
  State<MediaInfoWorkbenchPage> createState() => _MediaInfoWorkbenchPageState();
}

class _MediaInfoWorkbenchPageState extends State<MediaInfoWorkbenchPage> {
  late final MediaInfoWorkbenchController _controller =
      MediaInfoWorkbenchController();

  @override
  void initState() {
    super.initState();
    _controller.initialize();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('xue_hua_media_info Workbench'),
          actions: <Widget>[
            IconButton(
              tooltip: 'Re-inspect Current Sample',
              onPressed: _controller.inspectSelectedSample,
              icon: const Icon(Icons.refresh),
            ),
            IconButton(
              tooltip: 'Run All 7 Samples',
              onPressed: _controller.runBatchMatrix,
              icon: const Icon(Icons.bolt),
            ),
          ],
          bottom: const TabBar(
            isScrollable: true,
            tabs: <Widget>[
              Tab(
                icon: Icon(Icons.perm_media_outlined),
                text: 'Samples & Inspector',
              ),
              Tab(
                icon: Icon(Icons.motion_photos_on_outlined),
                text: 'Motion Photo Lab',
              ),
              Tab(
                icon: Icon(Icons.science_outlined),
                text: 'Custom & Errors',
              ),
              Tab(
                icon: Icon(Icons.terminal),
                text: 'Batch Matrix & Logs',
              ),
            ],
          ),
        ),
        body: SelectionArea(
          child: Column(
            children: <Widget>[
              StatusBanner(controller: _controller),
              Expanded(
                child: TabBarView(
                  children: <Widget>[
                    SamplesInspectorTab(controller: _controller),
                    MotionPhotoTab(controller: _controller),
                    CustomAndErrorsTab(controller: _controller),
                    BatchMatrixTab(controller: _controller),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
