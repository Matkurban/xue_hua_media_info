import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart';
import 'package:xue_hua_media_info/xue_hua_media_info.dart';

import '../constants/sample_presets.dart';
import '../controllers/media_info_workbench_controller.dart';
import '../widgets/workbench_section_card.dart';

/// Tab 4: One-click 7-sample full matrix verification and diagnostic log feed.
class BatchMatrixTab extends StatelessWidget {
  const BatchMatrixTab({super.key, required this.controller});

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
                  Icon(Icons.playlist_play, color: colors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Full 7-Sample Verification Matrix',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  SignalBuilder(
                    builder: (BuildContext context) => FilledButton.icon(
                      key: const ValueKey<String>('btn-run-batch-matrix'),
                      onPressed: controller.isBusy.value
                          ? null
                          : controller.runBatchMatrix,
                      icon: const Icon(Icons.bolt, size: 18),
                      label: const Text('Run All 7 Samples'),
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),
              SignalBuilder(
                builder: (BuildContext context) {
                  final List<BatchMatrixEntry> entries =
                      controller.batchResults.value;
                  if (entries.isEmpty) {
                    return const Text(
                      'Tap "Run All 7 Samples" to probe and read every bundled '
                      'JPEG, PNG, Motion Photo, MOV, MP4, and WAV asset.',
                    );
                  }
                  return Column(
                    children: entries.map((BatchMatrixEntry entry) {
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          entry.isSuccess
                              ? Icons.check_circle_outline
                              : Icons.error_outline,
                          color: entry.isSuccess ? Colors.green : colors.error,
                        ),
                        title: Text(
                          '${entry.preset.title} (${entry.preset.badge})',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          entry.error ?? _summarizeMetadata(entry.metadata!),
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 12,
                          ),
                        ),
                        trailing: Chip(
                          label: Text('${entry.elapsedMs} ms'),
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
        const SizedBox(height: 16),
        WorkbenchSectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Icon(Icons.terminal, size: 18, color: colors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Event & Diagnostic Log',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: controller.clearLogs,
                    child: const Text('Clear'),
                  ),
                ],
              ),
              const Divider(height: 20),
              SignalBuilder(
                builder: (BuildContext context) {
                  final List<String> entries = controller.logs.value;
                  if (entries.isEmpty) {
                    return const Text('No events recorded yet.');
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: entries
                        .map(
                          (String line) => Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Text(
                              line,
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 12,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _summarizeMetadata(MediaMetadata meta) {
    return switch (meta) {
      ImageMetadata() =>
        'Image • ${meta.size ?? "-"} • make=${meta.make ?? "-"} • '
            'motion=${meta.hasMotionPhoto} • pngText=${meta.pngText.length}',
      VideoMetadata() =>
        'Video • ${meta.size ?? "-"} • duration=${formatDuration(meta.duration)} '
            '• rot=${meta.rotationDegrees ?? 0}°',
      AudioMetadata() =>
        'Audio • duration=${formatDuration(meta.duration)} • '
            '${meta.sampleRate ?? "-"} Hz • ${meta.channelCount ?? "-"} ch',
    };
  }
}
