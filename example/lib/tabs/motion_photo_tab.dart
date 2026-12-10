import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart';
import 'package:xue_hua_media_info/xue_hua_media_info.dart';

import '../controllers/media_info_workbench_controller.dart';
import '../widgets/metadata_detail_card.dart';
import '../widgets/workbench_section_card.dart';

/// Tab 2: Dedicated Motion Photo inspection comparing a synthetic Pixel Motion
/// Photo (`GCamera:MotionPhotoOffset`) against a plain EXIF JPEG.
class MotionPhotoTab extends StatelessWidget {
  const MotionPhotoTab({super.key, required this.controller});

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
                  Icon(Icons.motion_photos_on, color: colors.primary),
                  const SizedBox(width: 8),
                  Text(
                    'Motion Photo / Live Photo Trailer Lab',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Verifies `ImageMetadata.hasMotionPhoto` detection and '
                '`MediaInfo.readMotionPhoto()` embedded MP4 trailer extraction '
                'vs. `trackNotFound` on standard JPEGs.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 14),
              SignalBuilder(
                builder: (BuildContext context) {
                  final bool busy = controller.isBusy.value;
                  return Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: <Widget>[
                      FilledButton.icon(
                        key: const ValueKey<String>('btn-motion-extract'),
                        onPressed: busy
                            ? null
                            : () => controller.inspectMotionPhotoSample(
                                useMotionSample: true,
                              ),
                        icon: const Icon(Icons.play_circle_outline),
                        label: const Text('Inspect Pixel Motion Photo'),
                      ),
                      OutlinedButton.icon(
                        key: const ValueKey<String>('btn-motion-plain'),
                        onPressed: busy
                            ? null
                            : () => controller.inspectMotionPhotoSample(
                                useMotionSample: false,
                              ),
                        icon: const Icon(Icons.image_not_supported_outlined),
                        label: const Text('Test Plain JPEG (trackNotFound)'),
                      ),
                    ],
                  );
                },
              ),
              SignalBuilder(
                builder: (BuildContext context) {
                  final String? status = controller.motionStatusMessage.value;
                  if (status == null) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        status,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SignalBuilder(
          builder: (BuildContext context) {
            final ImageMetadata? cover = controller.motionCoverMetadata.value;
            final VideoMetadata? trailer =
                controller.motionTrailerMetadata.value;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (cover != null)
                  MetadataDetailCard(
                    metadata: cover,
                    title: 'Cover Still Image (readImage)',
                  ),
                if (trailer != null) ...<Widget>[
                  const SizedBox(height: 12),
                  MetadataDetailCard(
                    metadata: trailer,
                    title: 'Embedded Motion Video Trailer (readMotionPhoto)',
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
