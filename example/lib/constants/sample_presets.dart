import 'package:material_ui/material_ui.dart';
import 'package:xue_hua_media_info/xue_hua_media_info.dart';

/// How a bundled sample is fed into [MediaInfo].
enum SourceDeliveryMode {
  asset('Asset', 'MediaSource.asset'),
  bytes('Bytes', 'MediaSource.bytes'),
  tempFile('Temp File', 'MediaSource.file');

  const SourceDeliveryMode(this.label, this.apiName);

  final String label;
  final String apiName;
}

/// Bundled sample media entry used by the interactive workbench.
final class SampleMediaPreset {
  const SampleMediaPreset({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.assetPath,
    required this.expectedKind,
    required this.badge,
    this.isMotionPhoto = false,
  });

  final String id;
  final String title;
  final String subtitle;
  final String assetPath;
  final MediaKind expectedKind;
  final String badge;
  final bool isMotionPhoto;

  IconData get icon => switch (expectedKind) {
    MediaKind.image =>
      isMotionPhoto ? Icons.motion_photos_on_outlined : Icons.image_outlined,
    MediaKind.video => Icons.movie_outlined,
    MediaKind.audio => Icons.audiotrack_outlined,
  };
}

/// All 7 bundled test media files shipped in `example/assets/testdata/`.
const List<SampleMediaPreset> kSampleMediaPresets = <SampleMediaPreset>[
  SampleMediaPreset(
    id: 'exif_jpg',
    title: 'EXIF JPEG Photo',
    subtitle: 'Full camera EXIF, GPS coordinates, orientation & timestamps',
    assetPath: 'assets/testdata/exif.jpg',
    expectedKind: MediaKind.image,
    badge: 'JPEG',
  ),
  SampleMediaPreset(
    id: 'sample_text_png',
    title: 'PNG with tEXt Chunks',
    subtitle: '8×8 PNG carrying Author=XueHua tEXt metadata chunk',
    assetPath: 'assets/testdata/sample_text.png',
    expectedKind: MediaKind.image,
    badge: 'PNG',
  ),
  SampleMediaPreset(
    id: 'mislabeled_png',
    title: 'Mislabeled JPEG (.png)',
    subtitle: 'JPEG payload with .png extension — verifies magic-byte sniffing',
    assetPath: 'assets/testdata/exif.png',
    expectedKind: MediaKind.image,
    badge: 'MAGIC',
  ),
  SampleMediaPreset(
    id: 'motion_photo',
    title: 'Pixel Motion Photo',
    subtitle: 'Synthetic JPEG + embedded MP4 trailer (GCamera:MotionPhotoOffset)',
    assetPath: 'assets/testdata/motion_photo_pixel_synth.jpg',
    expectedKind: MediaKind.image,
    badge: 'MOTION',
    isMotionPhoto: true,
  ),
  SampleMediaPreset(
    id: 'meta_mov',
    title: 'QuickTime MOV Video',
    subtitle: 'MOV container with duration, resolution, rotation & device tags',
    assetPath: 'assets/testdata/meta.mov',
    expectedKind: MediaKind.video,
    badge: 'MOV',
  ),
  SampleMediaPreset(
    id: 'clip_mp4',
    title: 'H.264 MP4 Clip',
    subtitle: '320×240 MP4 clip for cross-platform video container parsing',
    assetPath: 'assets/testdata/clip.mp4',
    expectedKind: MediaKind.video,
    badge: 'MP4',
  ),
  SampleMediaPreset(
    id: 'tone_wav',
    title: 'PCM WAVE Audio',
    subtitle: 'RIFF/WAVE audio verifying duration, sample rate & channel count',
    assetPath: 'assets/testdata/tone.wav',
    expectedKind: MediaKind.audio,
    badge: 'WAV',
  ),
];

/// Formats a byte count into a compact human-readable string.
String formatByteSize(int bytes) {
  if (bytes <= 0) return '0 B';
  if (bytes < 1024) return '$bytes B';
  final double kb = bytes / 1024.0;
  if (kb < 1024.0) return '${kb.toStringAsFixed(1)} KB';
  final double mb = kb / 1024.0;
  return '${mb.toStringAsFixed(2)} MB';
}

/// Formats a [Duration] into a readable string (e.g. `1.25 s` or `02:14.5`).
String formatDuration(Duration? duration) {
  if (duration == null) return '-';
  final int ms = duration.inMilliseconds;
  if (ms < 1000) return '$ms ms';
  if (ms < 60000) return '${(ms / 1000.0).toStringAsFixed(2)} s ($ms ms)';
  final int minutes = duration.inMinutes;
  final double seconds = (ms - minutes * 60000) / 1000.0;
  return '${minutes.toString().padLeft(2, '0')}:'
      '${seconds.toStringAsFixed(1).padLeft(4, '0')} ($ms ms)';
}

/// Formats a bitrate in bits per second into `kbps` / `Mbps`.
String formatBitrate(int? bps) {
  if (bps == null || bps <= 0) return '-';
  if (bps < 1000) return '$bps bps';
  if (bps < 1000000) return '${(bps / 1000.0).toStringAsFixed(1)} kbps';
  return '${(bps / 1000000.0).toStringAsFixed(2)} Mbps';
}
