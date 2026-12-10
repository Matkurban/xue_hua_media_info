import 'dart:typed_data';

import 'package:xue_hua_media_info/xue_hua_media_info.dart';

/// Immutable descriptor passed to the media metadata detail page.
final class MediaDetailTarget {
  const MediaDetailTarget({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.source,
    this.assetPreviewPath,
    this.bytesPreview,
    this.fileSizeBytes,
  });

  final String id;
  final String title;
  final String subtitle;
  final MediaSource source;
  final String? assetPreviewPath;
  final Uint8List? bytesPreview;
  final int? fileSizeBytes;
}
