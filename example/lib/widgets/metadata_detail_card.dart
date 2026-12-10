import 'package:material_ui/material_ui.dart';
import 'package:xue_hua_media_info/xue_hua_media_info.dart';

import '../constants/sample_presets.dart';
import 'workbench_section_card.dart';

/// Displays typed fields for [ImageMetadata], [VideoMetadata], or
/// [AudioMetadata] in a clean Material 3 card.
///
/// Uses plain [Text] (relying on the outer [SelectionArea]) so macOS
/// accessibility updates never hit Flutter's `SelectableText` regression.
class MetadataDetailCard extends StatelessWidget {
  const MetadataDetailCard({
    super.key,
    required this.metadata,
    this.title,
    this.probedKind,
    this.elapsedMs,
    this.byteLength,
  });

  final MediaMetadata metadata;
  final String? title;
  final MediaKind? probedKind;
  final int? elapsedMs;
  final int? byteLength;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final (IconData icon, String kindLabel) = switch (metadata) {
      ImageMetadata() => (Icons.image_outlined, 'ImageMetadata'),
      VideoMetadata() => (Icons.movie_outlined, 'VideoMetadata'),
      AudioMetadata() => (Icons.audiotrack_outlined, 'AudioMetadata'),
    };

    return WorkbenchSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Icon(icon, color: colors.primary),
              Text(
                title ?? kindLabel,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              Chip(
                label: Text(kindLabel),
                visualDensity: VisualDensity.compact,
              ),
              if (probedKind != null)
                Chip(
                  label: Text('probe: ${probedKind!.name}'),
                  visualDensity: VisualDensity.compact,
                ),
              if (elapsedMs != null)
                Chip(
                  label: Text('${elapsedMs}ms'),
                  visualDensity: VisualDensity.compact,
                ),
              if (byteLength != null)
                Chip(
                  label: Text(formatByteSize(byteLength!)),
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
          const Divider(height: 24),
          ...switch (metadata) {
            ImageMetadata image => <Widget>[
              _MetadataFieldRow(
                label: 'Dimensions',
                value: image.size == null
                    ? '-'
                    : '${image.size!.width} × ${image.size!.height} px',
              ),
              _MetadataFieldRow(
                label: 'Orientation',
                value: image.orientation?.toString() ?? '-',
              ),
              _MetadataFieldRow(label: 'Camera Make', value: image.make ?? '-'),
              _MetadataFieldRow(
                label: 'Camera Model',
                value: image.model ?? '-',
              ),
              _MetadataFieldRow(
                label: 'Software',
                value: image.software ?? '-',
              ),
              _MetadataFieldRow(
                label: 'Date Original',
                value: image.dateTimeOriginal?.toIso8601String() ?? '-',
              ),
              _MetadataFieldRow(
                label: 'Date Digitized',
                value: image.dateTimeDigitized?.toIso8601String() ?? '-',
              ),
              _MetadataFieldRow(
                label: 'Date Modified',
                value: image.dateTimeModified?.toIso8601String() ?? '-',
              ),
              _MetadataFieldRow(
                label: 'GPS Location',
                value: _formatGps(image.gps),
              ),
              _MetadataFieldRow(
                label: 'Has Motion Photo',
                value: image.hasMotionPhoto ? 'Yes (true)' : 'No (false)',
              ),
              _MetadataFieldRow(
                label: 'PNG tEXt Chunks',
                value: image.pngText.isEmpty
                    ? '-'
                    : image.pngText
                          .map((c) => '${c.key}=${c.value}')
                          .join('  |  '),
              ),
              _MetadataFieldRow(
                label: 'Extra Tags',
                value: _formatExtraTags(image.extraTags),
              ),
            ],
            VideoMetadata video => <Widget>[
              _MetadataFieldRow(
                label: 'Duration',
                value: formatDuration(video.duration),
              ),
              _MetadataFieldRow(
                label: 'Resolution',
                value: video.size == null
                    ? '-'
                    : '${video.size!.width} × ${video.size!.height} px',
              ),
              _MetadataFieldRow(
                label: 'Bitrate',
                value: formatBitrate(video.bitrate),
              ),
              _MetadataFieldRow(
                label: 'Rotation',
                value: video.rotationDegrees != null
                    ? '${video.rotationDegrees}°'
                    : '-',
              ),
              _MetadataFieldRow(label: 'Device Make', value: video.make ?? '-'),
              _MetadataFieldRow(
                label: 'Device Model',
                value: video.model ?? '-',
              ),
              _MetadataFieldRow(
                label: 'GPS Location',
                value: _formatGps(video.gps),
              ),
              _MetadataFieldRow(
                label: 'Extra Tags',
                value: _formatExtraTags(video.extraTags),
              ),
            ],
            AudioMetadata audio => <Widget>[
              _MetadataFieldRow(
                label: 'Duration',
                value: formatDuration(audio.duration),
              ),
              _MetadataFieldRow(
                label: 'Sample Rate',
                value: audio.sampleRate != null ? '${audio.sampleRate} Hz' : '-',
              ),
              _MetadataFieldRow(
                label: 'Channels',
                value: audio.channelCount != null
                    ? '${audio.channelCount}'
                    : '-',
              ),
              _MetadataFieldRow(
                label: 'Bitrate',
                value: formatBitrate(audio.bitrate),
              ),
              _MetadataFieldRow(label: 'Device Make', value: audio.make ?? '-'),
              _MetadataFieldRow(
                label: 'Device Model',
                value: audio.model ?? '-',
              ),
              _MetadataFieldRow(
                label: 'GPS Location',
                value: _formatGps(audio.gps),
              ),
              _MetadataFieldRow(
                label: 'Extra Tags',
                value: _formatExtraTags(audio.extraTags),
              ),
            ],
          },
        ],
      ),
    );
  }

  String _formatGps(GpsLocation? gps) {
    if (gps == null) return '-';
    final String base =
        '${gps.latitude.toStringAsFixed(6)}, ${gps.longitude.toStringAsFixed(6)}';
    if (gps.altitudeMeters == null) return base;
    return '$base (alt ${gps.altitudeMeters!.toStringAsFixed(1)} m)';
  }

  String _formatExtraTags(List<MetadataTag> tags) {
    if (tags.isEmpty) return '-';
    return tags.map((t) => '${t.name}=${t.displayValue}').join(', ');
  }
}

class _MetadataFieldRow extends StatelessWidget {
  const _MetadataFieldRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5),
            ),
          ),
        ],
      ),
    );
  }
}
