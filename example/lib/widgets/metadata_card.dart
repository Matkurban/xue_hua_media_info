import 'package:material_ui/material_ui.dart';
import 'package:xue_hua_media_info/xue_hua_media_info.dart';

import '../constants/sample_presets.dart';
import 'section_card.dart';

/// Clean, readable metadata card for [ImageMetadata], [VideoMetadata], or
/// [AudioMetadata].
class MetadataCard extends StatelessWidget {
  const MetadataCard({
    super.key,
    required this.metadata,
    this.title,
    this.elapsedMs,
  });

  final MediaMetadata metadata;
  final String? title;
  final int? elapsedMs;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final (IconData icon, String kindLabel) = switch (metadata) {
      ImageMetadata() => (Icons.image_outlined, '图片元数据'),
      VideoMetadata() => (Icons.movie_outlined, '视频元数据'),
      AudioMetadata() => (Icons.audiotrack_outlined, '音频元数据'),
    };

    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, color: colors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title ?? kindLabel,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (elapsedMs != null)
                Chip(
                  label: Text('${elapsedMs}ms'),
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
          const Divider(height: 24),
          ...switch (metadata) {
            ImageMetadata image => <Widget>[
              _MetadataRow(
                label: '分辨率',
                value: image.size == null
                    ? '-'
                    : '${image.size!.width} × ${image.size!.height}',
              ),
              _MetadataRow(
                label: '方向',
                value: image.orientation?.toString() ?? '-',
              ),
              _MetadataRow(label: '设备厂商', value: image.make ?? '-'),
              _MetadataRow(label: '设备型号', value: image.model ?? '-'),
              _MetadataRow(label: '软件', value: image.software ?? '-'),
              _MetadataRow(
                label: '拍摄时间',
                value: image.dateTimeOriginal?.toIso8601String() ?? '-',
              ),
              _MetadataRow(
                label: '修改时间',
                value: image.dateTimeModified?.toIso8601String() ?? '-',
              ),
              _MetadataRow(label: 'GPS 坐标', value: _formatGps(image.gps)),
              _MetadataRow(
                label: '动态照片',
                value: image.hasMotionPhoto ? '是 (包含内嵌视频)' : '否',
              ),
              if (image.pngText.isNotEmpty)
                _MetadataRow(
                  label: 'PNG tEXt',
                  value: image.pngText
                      .map((c) => '${c.key}=${c.value}')
                      .join(', '),
                ),
            ],
            VideoMetadata video => <Widget>[
              _MetadataRow(label: '时长', value: formatDuration(video.duration)),
              _MetadataRow(
                label: '分辨率',
                value: video.size == null
                    ? '-'
                    : '${video.size!.width} × ${video.size!.height}',
              ),
              _MetadataRow(label: '码率', value: formatBitrate(video.bitrate)),
              _MetadataRow(
                label: '旋转角度',
                value: video.rotationDegrees != null
                    ? '${video.rotationDegrees}°'
                    : '-',
              ),
              _MetadataRow(label: '设备厂商', value: video.make ?? '-'),
              _MetadataRow(label: '设备型号', value: video.model ?? '-'),
              _MetadataRow(label: 'GPS 坐标', value: _formatGps(video.gps)),
            ],
            AudioMetadata audio => <Widget>[
              _MetadataRow(label: '时长', value: formatDuration(audio.duration)),
              _MetadataRow(
                label: '采样率',
                value: audio.sampleRate != null
                    ? '${audio.sampleRate} Hz'
                    : '-',
              ),
              _MetadataRow(
                label: '声道数',
                value: audio.channelCount != null
                    ? '${audio.channelCount}'
                    : '-',
              ),
              _MetadataRow(label: '码率', value: formatBitrate(audio.bitrate)),
              _MetadataRow(label: '设备厂商', value: audio.make ?? '-'),
              _MetadataRow(label: '设备型号', value: audio.model ?? '-'),
            ],
          },
        ],
      ),
    );
  }

  String _formatGps(GpsLocation? gps) {
    if (gps == null) return '-';
    final String coords =
        '${gps.latitude.toStringAsFixed(6)}, ${gps.longitude.toStringAsFixed(6)}';
    if (gps.altitudeMeters == null) return coords;
    return '$coords (海拔 ${gps.altitudeMeters!.toStringAsFixed(1)} m)';
  }
}

class _MetadataRow extends StatelessWidget {
  const _MetadataRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 88,
            child: Text(
              label,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
