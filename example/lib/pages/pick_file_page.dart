import 'package:material_ui/material_ui.dart';
import 'package:signal_wire/signal_wire.dart';
import 'package:xue_hua_adaptive_sliding_layout/xue_hua_adaptive_sliding_layout.dart';
import 'package:xue_hua_file_operations/xue_hua_file_operations.dart';

import '../constants/sample_presets.dart';
import '../controllers/pick_file_controller.dart';
import '../models/media_detail_target.dart';
import '../widgets/section_card.dart';

/// Page 1 (`/pick`): Pick local image, video, or audio files via
/// `xue_hua_file_operations` and inspect their metadata.
class PickFilePage extends WireView<PickFileController> {
  const PickFilePage({super.key});

  @override
  PickFileController wire() => PickFileController();

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('选择文件')),
      body: SelectionArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    '选择本地媒体文件',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '点击下方按钮选择图片、视频或音频，系统将自动读取并展示元数据。',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 16),
                  SignalBuilder(
                    builder: (BuildContext context) {
                      final bool busy = controller.isPicking.value;
                      return Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: <Widget>[
                          _PickActionButton(
                            key: const ValueKey<String>('btn-pick-image'),
                            icon: Icons.image_outlined,
                            label: '选择图片',
                            filled: true,
                            onPressed: busy
                                ? null
                                : () async {
                                    final MediaDetailTarget? target =
                                        await controller.pickFile(
                                          FileType.image,
                                        );
                                    if (target != null && context.mounted) {
                                      AdaptiveRouter.of(context).pushNamed(
                                        '/pick/detail',
                                        arguments: target,
                                      );
                                    }
                                  },
                          ),
                          _PickActionButton(
                            key: const ValueKey<String>('btn-pick-video'),
                            icon: Icons.movie_outlined,
                            label: '选择视频',
                            onPressed: busy
                                ? null
                                : () async {
                                    final MediaDetailTarget? target =
                                        await controller.pickFile(
                                          FileType.video,
                                        );
                                    if (target != null && context.mounted) {
                                      AdaptiveRouter.of(context).pushNamed(
                                        '/pick/detail',
                                        arguments: target,
                                      );
                                    }
                                  },
                          ),
                          _PickActionButton(
                            key: const ValueKey<String>('btn-pick-any'),
                            icon: Icons.folder_open_outlined,
                            label: '选择任意文件',
                            onPressed: busy
                                ? null
                                : () async {
                                    final MediaDetailTarget? target =
                                        await controller.pickFile(FileType.any);
                                    if (target != null && context.mounted) {
                                      AdaptiveRouter.of(context).pushNamed(
                                        '/pick/detail',
                                        arguments: target,
                                      );
                                    }
                                  },
                          ),
                        ],
                      );
                    },
                  ),
                  SignalBuilder(
                    builder: (BuildContext context) {
                      final String? error = controller.errorMessage.value;
                      if (error == null) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(
                          error,
                          style: TextStyle(color: colors.error, fontSize: 13),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SignalBuilder(
              builder: (BuildContext context) {
                final List<MediaDetailTarget> items = controller.recentFiles;
                return SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              '最近选择 (${items.length})',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ),
                          if (items.isNotEmpty)
                            TextButton(
                              onPressed: controller.clearHistory,
                              child: const Text('清空'),
                            ),
                        ],
                      ),
                      const Divider(height: 20),
                      if (items.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Text(
                            '暂未选择文件。选择后会显示在这里，点击可随时重新查看元数据。',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        )
                      else
                        Column(
                          children: items.map((MediaDetailTarget target) {
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(
                                Icons.insert_drive_file_outlined,
                              ),
                              title: Text(
                                target.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(
                                target.fileSizeBytes != null
                                    ? '${formatByteSize(target.fileSizeBytes!)} • ${target.subtitle}'
                                    : target.subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () {
                                AdaptiveRouter.of(
                                  context,
                                ).pushNamed('/pick/detail', arguments: target);
                              },
                            );
                          }).toList(),
                        ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _PickActionButton extends StatelessWidget {
  const _PickActionButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.filled = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    if (filled) {
      return FilledButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 18),
        label: Text(label),
      );
    }
    return FilledButton.tonalIcon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(label),
    );
  }
}
