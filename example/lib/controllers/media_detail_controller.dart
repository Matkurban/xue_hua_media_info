import 'package:signal_wire/signal_wire.dart';
import 'package:xue_hua_media_info/xue_hua_media_info.dart';

import '../models/media_detail_target.dart';

/// Page-scoped `signal_wire` controller that reads metadata for a single
/// [MediaDetailTarget] via `MediaInfo`.
class MediaDetailController extends WireController {
  MediaDetailController({required this.target});

  final MediaDetailTarget target;

  late final FlutterSignal<bool> isLoading;
  late final FlutterSignal<bool> isExtractingMotion;
  late final FlutterSignal<MediaKind?> kind;
  late final FlutterSignal<MediaMetadata?> metadata;
  late final FlutterSignal<VideoMetadata?> motionVideo;
  late final FlutterSignal<int?> elapsedMs;
  late final FlutterSignal<String?> errorMessage;
  late final FlutterSignal<String?> motionErrorMessage;

  @override
  void onInit() {
    super.onInit();
    isLoading = createSignal<bool>(true);
    isExtractingMotion = createSignal<bool>(false);
    kind = createSignal<MediaKind?>(null);
    metadata = createSignal<MediaMetadata?>(null);
    motionVideo = createSignal<VideoMetadata?>(null);
    elapsedMs = createSignal<int?>(null);
    errorMessage = createSignal<String?>(null);
    motionErrorMessage = createSignal<String?>(null);
    load();
  }

  /// Probes and reads metadata for [target].
  Future<void> load() async {
    isLoading.value = true;
    errorMessage.value = null;
    motionVideo.value = null;
    motionErrorMessage.value = null;

    final Stopwatch sw = Stopwatch()..start();
    try {
      final MediaKind probed = await MediaInfo.probe(target.source);
      final MediaMetadata meta = await MediaInfo.read(target.source);
      sw.stop();
      if (isClosed) return;
      kind.value = probed;
      metadata.value = meta;
      elapsedMs.value = sw.elapsedMilliseconds;
    } on MediaInfoError catch (error) {
      sw.stop();
      if (isClosed) return;
      errorMessage.value = '[${error.code}] ${error.message}';
      elapsedMs.value = sw.elapsedMilliseconds;
    } catch (error) {
      sw.stop();
      if (isClosed) return;
      errorMessage.value = error.toString();
      elapsedMs.value = sw.elapsedMilliseconds;
    } finally {
      if (!isClosed) {
        isLoading.value = false;
      }
    }
  }

  /// Extracts the embedded video metadata when [metadata] is a Motion Photo.
  Future<void> extractMotionPhoto() async {
    if (isExtractingMotion.value) return;
    isExtractingMotion.value = true;
    motionErrorMessage.value = null;

    try {
      final VideoMetadata clip = await MediaInfo.readMotionPhoto(target.source);
      if (isClosed) return;
      motionVideo.value = clip;
    } on MediaInfoError catch (error) {
      if (isClosed) return;
      motionErrorMessage.value = '[${error.code}] ${error.message}';
    } catch (error) {
      if (isClosed) return;
      motionErrorMessage.value = error.toString();
    } finally {
      if (!isClosed) {
        isExtractingMotion.value = false;
      }
    }
  }
}
