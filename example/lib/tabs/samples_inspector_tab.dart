import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart';
import 'package:xue_hua_media_info/xue_hua_media_info.dart';

import '../constants/sample_presets.dart';
import '../controllers/media_info_workbench_controller.dart';
import '../widgets/metadata_detail_card.dart';
import '../widgets/workbench_section_card.dart';

/// Tab 1: Interactive sample selector, [MediaSource] delivery switcher,
/// explicit typed API buttons, and structured metadata inspector.
class SamplesInspectorTab extends StatelessWidget {
  const SamplesInspectorTab({super.key, required this.controller});

  final MediaInfoWorkbenchController controller;

  @override
  Widget build(BuildContext context) {
    final bool wide = MediaQuery.sizeOf(context).width >= 960;
    if (wide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SizedBox(
            width: 360,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: _SampleSelectorSection(controller: controller),
            ),
          ),
          const VerticalDivider(width: 1),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: _InspectorSection(controller: controller),
            ),
          ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        _SampleSelectorSection(controller: controller),
        const SizedBox(height: 16),
        _InspectorSection(controller: controller),
      ],
    );
  }
}

class _SampleSelectorSection extends StatelessWidget {
  const _SampleSelectorSection({required this.controller});

  final MediaInfoWorkbenchController controller;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return WorkbenchSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.folder_copy_outlined, color: colors.primary),
              const SizedBox(width: 8),
              Text(
                'Bundled Test Media (${kSampleMediaPresets.length})',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SignalBuilder(
            builder: (BuildContext context) {
              final SourceDeliveryMode activeMode = controller.sourceMode.value;
              return SegmentedButton<SourceDeliveryMode>(
                showSelectedIcon: false,
                segments: <ButtonSegment<SourceDeliveryMode>>[
                  const ButtonSegment<SourceDeliveryMode>(
                    value: SourceDeliveryMode.asset,
                    label: Text('Asset'),
                  ),
                  const ButtonSegment<SourceDeliveryMode>(
                    value: SourceDeliveryMode.bytes,
                    label: Text('Bytes'),
                  ),
                  if (!kIsWeb)
                    const ButtonSegment<SourceDeliveryMode>(
                      value: SourceDeliveryMode.tempFile,
                      label: Text('File'),
                    ),
                ],
                selected: <SourceDeliveryMode>{activeMode},
                onSelectionChanged: (Set<SourceDeliveryMode> next) {
                  controller.setSourceMode(next.first);
                },
              );
            },
          ),
          const Divider(height: 24),
          SignalBuilder(
            builder: (BuildContext context) {
              final SampleMediaPreset selected =
                  controller.selectedPreset.value;
              return Column(
                children: kSampleMediaPresets.map((SampleMediaPreset preset) {
                  final bool isSelected = preset.id == selected.id;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: ListTile(
                      key: ValueKey<String>('sample-${preset.id}'),
                      selected: isSelected,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      selectedTileColor: colors.primaryContainer.withValues(
                        alpha: 0.45,
                      ),
                      leading: Icon(preset.icon),
                      title: Text(
                        preset.title,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        preset.subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: Chip(
                        label: Text(
                          preset.badge,
                          style: const TextStyle(fontSize: 11),
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                      onTap: () => controller.selectPreset(preset),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _InspectorSection extends StatelessWidget {
  const _InspectorSection({required this.controller});

  final MediaInfoWorkbenchController controller;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        WorkbenchSectionCard(
          child: SignalBuilder(
            builder: (BuildContext context) {
              final SampleMediaPreset preset = controller.selectedPreset.value;
              final SourceDeliveryMode mode = controller.sourceMode.value;
              final bool busy = controller.isBusy.value;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      if (preset.expectedKind == MediaKind.image)
                        Padding(
                          padding: const EdgeInsets.only(right: 14),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.asset(
                              preset.assetPath,
                              width: 64,
                              height: 64,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Container(
                                width: 64,
                                height: 64,
                                color: colors.surfaceContainerHighest,
                                child: Icon(preset.icon),
                              ),
                            ),
                          ),
                        ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              preset.title,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${mode.apiName}(${preset.assetPath})',
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              preset.subtitle,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      FilledButton.icon(
                        key: const ValueKey<String>('btn-api-read'),
                        onPressed: busy
                            ? null
                            : controller.inspectSelectedSample,
                        icon: const Icon(Icons.auto_awesome, size: 18),
                        label: const Text('MediaInfo.read'),
                      ),
                      FilledButton.tonalIcon(
                        key: const ValueKey<String>('btn-api-probe'),
                        onPressed: busy
                            ? null
                            : () => controller.runTypedApi('probe'),
                        icon: const Icon(Icons.radar, size: 18),
                        label: const Text('probe'),
                      ),
                      OutlinedButton.icon(
                        key: const ValueKey<String>('btn-api-read-image'),
                        onPressed: busy
                            ? null
                            : () => controller.runTypedApi('readImage'),
                        icon: const Icon(Icons.image_search, size: 18),
                        label: const Text('readImage'),
                      ),
                      OutlinedButton.icon(
                        key: const ValueKey<String>('btn-api-read-av'),
                        onPressed: busy
                            ? null
                            : () => controller.runTypedApi('readAv'),
                        icon: const Icon(Icons.video_file_outlined, size: 18),
                        label: const Text('readAv'),
                      ),
                      OutlinedButton.icon(
                        key: const ValueKey<String>('btn-api-motion'),
                        onPressed: busy
                            ? null
                            : () => controller.runTypedApi('readMotionPhoto'),
                        icon: const Icon(
                          Icons.motion_photos_on_outlined,
                          size: 18,
                        ),
                        label: const Text('readMotionPhoto'),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        SignalBuilder(
          builder: (BuildContext context) {
            final String? error = controller.lastErrorText.value;
            final MediaMetadata? meta = controller.currentMetadata.value;
            final bool busy = controller.isBusy.value;

            if (busy && meta == null && error == null) {
              return const Card(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                ),
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (error != null)
                  Card(
                    color: colors.errorContainer,
                    elevation: 0,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: <Widget>[
                          Icon(
                            Icons.error_outline,
                            color: colors.onErrorContainer,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              error,
                              key: const ValueKey<String>('inspector-error'),
                              style: TextStyle(
                                color: colors.onErrorContainer,
                                fontFamily: 'monospace',
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (meta != null) ...<Widget>[
                  if (error != null) const SizedBox(height: 12),
                  MetadataDetailCard(
                    key: const ValueKey<String>('inspector-metadata-card'),
                    metadata: meta,
                    title: controller.selectedPreset.value.title,
                    probedKind: controller.probedKind.value,
                    elapsedMs: controller.lastElapsedMs.value,
                    byteLength: controller.lastByteLength.value,
                  ),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}
