import 'package:material_ui/material_ui.dart';
import 'package:signal_wire/signal_wire.dart';
import 'package:xue_hua_media_info/xue_hua_media_info.dart';

import '../constants/sample_presets.dart';
import '../controllers/media_detail_controller.dart';
import '../models/media_detail_target.dart';
import '../widgets/metadata_card.dart';
import '../widgets/section_card.dart';

/// Detail page displaying metadata for either a picked file (`/pick/detail`)
/// or a bundled sample (`/samples/:id`).
///
/// Uses `WireScope<MediaDetailController>` keyed by `target.id` so each
/// media item has an isolated, auto-disposed `signal_wire` controller.
class MediaDetailPage extends StatelessWidget {
  const MediaDetailPage({super.key, required this.target});

  final MediaDetailTarget target;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return WireScope<MediaDetailController>(
      tag: target.id,
      create: () => MediaDetailController(target: target),
      builder: (BuildContext context, MediaDetailController controller) {
        return Scaffold(
          appBar: AppBar(
            title: Text(target.title, overflow: TextOverflow.ellipsis),
            actions: <Widget>[
              IconButton(
                tooltip: '重新读取',
                icon: const Icon(Icons.refresh),
                onPressed: controller.load,
              ),
            ],
          ),
          body: SelectionArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        target.title,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        target.fileSizeBytes != null
                            ? '${formatByteSize(target.fileSizeBytes!)} • ${target.subtitle}'
                            : target.subtitle,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      if (target.assetPreviewPath != null ||
                          target.bytesPreview != null) ...<Widget>[
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            width: double.infinity,
                            constraints: const BoxConstraints(maxHeight: 220),
                            color: colors.surfaceContainerHighest,
                            child: target.assetPreviewPath != null
                                ? Image.asset(
                                    target.assetPreviewPath!,
                                    fit: BoxFit.contain,
                                    errorBuilder:
                                        (
                                          BuildContext context,
                                          Object error,
                                          StackTrace? stackTrace,
                                        ) => const SizedBox.shrink(),
                                  )
                                : Image.memory(
                                    target.bytesPreview!,
                                    fit: BoxFit.contain,
                                    errorBuilder:
                                        (
                                          BuildContext context,
                                          Object error,
                                          StackTrace? stackTrace,
                                        ) => const SizedBox.shrink(),
                                  ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SignalBuilder(
                  builder: (BuildContext context) {
                    if (controller.isLoading.value) {
                      return const SectionCard(
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Center(child: CircularProgressIndicator()),
                        ),
                      );
                    }

                    final String? error = controller.errorMessage.value;
                    if (error != null) {
                      return SectionCard(
                        key: const ValueKey<String>('detail-error'),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Icon(Icons.error_outline, color: colors.error),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                error,
                                style: TextStyle(color: colors.error),
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    final MediaMetadata? meta = controller.metadata.value;
                    if (meta == null) {
                      return const SizedBox.shrink();
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        MetadataCard(
                          key: const ValueKey<String>('detail-metadata-card'),
                          metadata: meta,
                          elapsedMs: controller.elapsedMs.value,
                        ),
                        if (meta is ImageMetadata &&
                            meta.hasMotionPhoto) ...<Widget>[
                          const SizedBox(height: 16),
                          SectionCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  '动态照片 (Motion Photo)',
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '检测到该图片包含内嵌短视频，点击下方按钮提取视频元数据。',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                const SizedBox(height: 12),
                                FilledButton.tonalIcon(
                                  key: const ValueKey<String>(
                                    'btn-extract-motion',
                                  ),
                                  onPressed: controller.isExtractingMotion.value
                                      ? null
                                      : controller.extractMotionPhoto,
                                  icon: const Icon(Icons.motion_photos_on),
                                  label: Text(
                                    controller.isExtractingMotion.value
                                        ? '正在提取...'
                                        : '提取内嵌视频元数据',
                                  ),
                                ),
                                if (controller.motionErrorMessage.value !=
                                    null) ...<Widget>[
                                  const SizedBox(height: 12),
                                  Text(
                                    controller.motionErrorMessage.value!,
                                    style: TextStyle(
                                      color: colors.error,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                        if (controller.motionVideo.value != null) ...<Widget>[
                          const SizedBox(height: 16),
                          MetadataCard(
                            key: const ValueKey<String>('detail-motion-card'),
                            metadata: controller.motionVideo.value!,
                            title: '内嵌动态视频元数据',
                          ),
                        ],
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
