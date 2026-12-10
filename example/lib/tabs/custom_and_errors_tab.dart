import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart';

import '../controllers/media_info_workbench_controller.dart';
import '../widgets/workbench_section_card.dart';

/// Tab 3: Custom local file path testing (`MediaSource.file`) and structured
/// `MediaInfoError` contract verification matrix.
class CustomAndErrorsTab extends StatelessWidget {
  const CustomAndErrorsTab({super.key, required this.controller});

  final MediaInfoWorkbenchController controller;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        WorkbenchSectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Icon(Icons.insert_drive_file_outlined, color: colors.primary),
                  const SizedBox(width: 8),
                  Text(
                    'Local File Path Inspector (MediaSource.file)',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                kIsWeb
                    ? 'Local filesystem paths are unavailable on Web; use Asset or Bytes mode.'
                    : 'Enter an absolute path to any local JPEG, PNG, MP4, MOV, or WAV file.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              TextField(
                key: const ValueKey<String>('custom-path-field'),
                controller: controller.customPathController,
                enabled: !kIsWeb,
                decoration: const InputDecoration(
                  labelText: 'Absolute File Path',
                  hintText: '/path/to/photo.jpg or /path/to/video.mp4',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              SignalBuilder(
                builder: (BuildContext context) {
                  final bool busy = controller.isBusy.value;
                  return FilledButton.icon(
                    key: const ValueKey<String>('btn-read-custom-path'),
                    onPressed: (busy || kIsWeb)
                        ? null
                        : controller.inspectCustomFilePath,
                    icon: const Icon(Icons.search),
                    label: const Text('Probe & Read Local Path'),
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        WorkbenchSectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Icon(Icons.shield_outlined, color: colors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Structured Error Code Verification Matrix',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  SignalBuilder(
                    builder: (BuildContext context) => FilledButton.tonalIcon(
                      key: const ValueKey<String>('btn-run-error-matrix'),
                      onPressed: controller.isBusy.value
                          ? null
                          : controller.runErrorMatrix,
                      icon: const Icon(Icons.science_outlined, size: 18),
                      label: const Text('Run Error Matrix'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Validates stable `MediaInfoError.code` values across '
                '`wrongKind`, `trackNotFound`, `unsupportedFormat`, and `notFound`.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const Divider(height: 24),
              SignalBuilder(
                builder: (BuildContext context) {
                  final List<ErrorProbeResult> results =
                      controller.errorMatrixResults.value;
                  if (results.isEmpty) {
                    return const Text(
                      'Tap "Run Error Matrix" to verify all error codes.',
                    );
                  }
                  return Column(
                    children: results.map((ErrorProbeResult item) {
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          item.passed
                              ? Icons.check_circle_outline
                              : Icons.cancel_outlined,
                          color: item.passed ? Colors.green : colors.error,
                        ),
                        title: Text(
                          item.title,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          'actual=${item.actualCode} • ${item.message}',
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 12,
                          ),
                        ),
                        trailing: Chip(
                          label: Text(item.passed ? 'PASS' : 'FAIL'),
                          visualDensity: VisualDensity.compact,
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}
