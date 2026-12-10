import 'package:material_ui/material_ui.dart';
import 'package:xue_hua_media_info/xue_hua_media_info.dart';

/// A bundled sample media item shipped with the example app.
final class SampleMediaItem {
  const SampleMediaItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.assetPath,
    required this.expectedKind,
    required this.tag,
  });

  final String id;
  final String title;
  final String subtitle;
  final String assetPath;
  final MediaKind expectedKind;
  final String tag;

  IconData get icon => switch (expectedKind) {
    MediaKind.image =>
      id == 'motion_photo'
          ? Icons.motion_photos_on_outlined
          : Icons.image_outlined,
    MediaKind.video => Icons.movie_outlined,
    MediaKind.audio => Icons.audiotrack_outlined,
  };
}

/// Concise, representative bundled media samples.
const List<SampleMediaItem> kSampleMediaItems = <SampleMediaItem>[
  SampleMediaItem(
    id: 'exif_jpg',
    title: 'EXIF 照片',
    subtitle: '含相机型号、拍摄时间、方向与 GPS 信息 (exif.jpg)',
    assetPath: 'assets/testdata/exif.jpg',
    expectedKind: MediaKind.image,
    tag: 'JPEG',
  ),
  SampleMediaItem(
    id: 'sample_text_png',
    title: 'PNG 文本元数据',
    subtitle: '含 tEXt 块 Author=XueHua (sample_text.png)',
    assetPath: 'assets/testdata/sample_text.png',
    expectedKind: MediaKind.image,
    tag: 'PNG',
  ),
  SampleMediaItem(
    id: 'motion_photo',
    title: '动态照片 (Motion Photo)',
    subtitle: '含内嵌 MP4 视频轨道的 Pixel 动态照片',
    assetPath: 'assets/testdata/motion_photo_pixel_synth.jpg',
    expectedKind: MediaKind.image,
    tag: 'MOTION',
  ),
  SampleMediaItem(
    id: 'meta_mov',
    title: 'QuickTime 视频',
    subtitle: '含时长、分辨率、旋转角度与设备信息 (meta.mov)',
    assetPath: 'assets/testdata/meta.mov',
    expectedKind: MediaKind.video,
    tag: 'MOV',
  ),
  SampleMediaItem(
    id: 'tone_wav',
    title: 'WAVE 音频',
    subtitle: '含时长、采样率与声道数 (tone.wav)',
    assetPath: 'assets/testdata/tone.wav',
    expectedKind: MediaKind.audio,
    tag: 'WAV',
  ),
];

/// Looks up a bundled sample by [id].
SampleMediaItem? findSampleById(String? id) {
  if (id == null) return null;
  for (final SampleMediaItem item in kSampleMediaItems) {
    if (item.id == id) return item;
  }
  return null;
}

/// Formats a byte count into a human-readable string.
String formatByteSize(int bytes) {
  if (bytes <= 0) return '0 B';
  if (bytes < 1024) return '$bytes B';
  final double kb = bytes / 1024.0;
  if (kb < 1024.0) return '${kb.toStringAsFixed(1)} KB';
  return '${(kb / 1024.0).toStringAsFixed(2)} MB';
}

/// Formats a [Duration] into seconds or mm:ss.
String formatDuration(Duration? duration) {
  if (duration == null) return '-';
  final int ms = duration.inMilliseconds;
  if (ms < 1000) return '$ms ms';
  if (ms < 60000) return '${(ms / 1000.0).toStringAsFixed(2)} s';
  final int minutes = duration.inMinutes;
  final double seconds = (ms - minutes * 60000) / 1000.0;
  return '${minutes.toString().padLeft(2, '0')}:'
      '${seconds.toStringAsFixed(1).padLeft(4, '0')}';
}

/// Formats bitrate in bits per second into kbps / Mbps.
String formatBitrate(int? bps) {
  if (bps == null || bps <= 0) return '-';
  if (bps < 1000) return '$bps bps';
  if (bps < 1000000) return '${(bps / 1000.0).toStringAsFixed(1)} kbps';
  return '${(bps / 1000000.0).toStringAsFixed(2)} Mbps';
}
