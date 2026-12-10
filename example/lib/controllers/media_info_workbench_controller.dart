import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart';
import 'package:xue_hua_media_info/xue_hua_media_info.dart';

import '../constants/sample_presets.dart';
import '../utils/temp_file_helper.dart';

/// Result snapshot for a single sample in the batch verification matrix.
final class BatchMatrixEntry {
  const BatchMatrixEntry({
    required this.preset,
    required this.probedKind,
    required this.metadata,
    required this.elapsedMs,
    this.error,
  });

  final SampleMediaPreset preset;
  final MediaKind? probedKind;
  final MediaMetadata? metadata;
  final int elapsedMs;
  final String? error;

  bool get isSuccess => error == null && metadata != null;
}

/// Result snapshot for an error-path verification check.
final class ErrorProbeResult {
  const ErrorProbeResult({
    required this.title,
    required this.expectedCodes,
    required this.actualCode,
    required this.message,
    required this.passed,
  });

  final String title;
  final List<String> expectedCodes;
  final String actualCode;
  final String message;
  final bool passed;
}

/// Centralized `signals_flutter` controller for the `xue_hua_media_info`
/// workbench example.
class MediaInfoWorkbenchController {
  final TextEditingController customPathController = TextEditingController(
    text: '/tmp/xue_hua_missing_sample.jpg',
  );

  final Signal<SampleMediaPreset> selectedPreset = signal<SampleMediaPreset>(
    kSampleMediaPresets.first,
  );
  final Signal<SourceDeliveryMode> sourceMode = signal<SourceDeliveryMode>(
    SourceDeliveryMode.asset,
  );

  final Signal<bool> isBusy = signal<bool>(false);
  final Signal<String> statusLog = signal<String>(
    'Initializing media metadata workbench...',
  );
  final Signal<MediaKind?> probedKind = signal<MediaKind?>(null);
  final Signal<MediaMetadata?> currentMetadata = signal<MediaMetadata?>(null);
  final Signal<int?> lastElapsedMs = signal<int?>(null);
  final Signal<int?> lastByteLength = signal<int?>(null);
  final Signal<String?> lastErrorText = signal<String?>(null);

  final Signal<ImageMetadata?> motionCoverMetadata = signal<ImageMetadata?>(
    null,
  );
  final Signal<VideoMetadata?> motionTrailerMetadata = signal<VideoMetadata?>(
    null,
  );
  final Signal<String?> motionStatusMessage = signal<String?>(null);

  final Signal<List<BatchMatrixEntry>> batchResults =
      signal<List<BatchMatrixEntry>>(<BatchMatrixEntry>[]);
  final Signal<List<ErrorProbeResult>> errorMatrixResults =
      signal<List<ErrorProbeResult>>(<ErrorProbeResult>[]);
  final Signal<List<String>> logs = signal<List<String>>(<String>[]);
  final Signal<int> totalInspections = signal<int>(0);

  bool _disposed = false;

  /// Loads initial sample metadata on startup.
  Future<void> initialize() async {
    await inspectSelectedSample();
  }

  /// Releases resources held by the controller.
  void dispose() {
    _disposed = true;
    customPathController.dispose();
  }

  void _appendLog(String message) {
    if (_disposed) return;
    final String timestamp = DateTime.now().toIso8601String().substring(11, 19);
    logs.value = <String>['[$timestamp] $message', ...logs.value.take(79)];
    statusLog.value = message;
  }

  /// Clears the diagnostic log stream.
  void clearLogs() {
    if (_disposed) return;
    logs.value = <String>[];
    statusLog.value = 'Diagnostic log cleared.';
  }

  /// Selects a bundled sample preset and inspects it immediately.
  Future<void> selectPreset(SampleMediaPreset preset) async {
    if (_disposed) return;
    selectedPreset.value = preset;
    await inspectSelectedSample();
  }

  /// Switches the [MediaSource] delivery mode (`asset` / `bytes` / `file`).
  Future<void> setSourceMode(SourceDeliveryMode mode) async {
    if (_disposed) return;
    if (kIsWeb && mode == SourceDeliveryMode.tempFile) {
      _appendLog('Temp File mode is not supported on Web; keeping Bytes/Asset.');
      return;
    }
    sourceMode.value = mode;
    await inspectSelectedSample();
  }

  Future<({MediaSource source, int? byteLength, String? tempPath})>
  _prepareSource(SampleMediaPreset preset, SourceDeliveryMode mode) async {
    switch (mode) {
      case SourceDeliveryMode.asset:
        return (
          source: MediaSource.asset(preset.assetPath),
          byteLength: null,
          tempPath: null,
        );
      case SourceDeliveryMode.bytes:
        final ByteData data = await rootBundle.load(preset.assetPath);
        final Uint8List bytes = data.buffer.asUint8List(
          data.offsetInBytes,
          data.lengthInBytes,
        );
        return (
          source: MediaSource.bytes(bytes),
          byteLength: bytes.length,
          tempPath: null,
        );
      case SourceDeliveryMode.tempFile:
        final ByteData data = await rootBundle.load(preset.assetPath);
        final Uint8List bytes = data.buffer.asUint8List(
          data.offsetInBytes,
          data.lengthInBytes,
        );
        final String fileName = preset.assetPath.split('/').last;
        final String tempPath = await writeTempSampleFile(fileName, bytes);
        return (
          source: MediaSource.file(tempPath),
          byteLength: bytes.length,
          tempPath: tempPath,
        );
    }
  }

  /// Runs `MediaInfo.probe` + `MediaInfo.read` on the currently selected sample.
  Future<void> inspectSelectedSample() async {
    final SampleMediaPreset preset = selectedPreset.value;
    final SourceDeliveryMode mode = sourceMode.value;
    if (_disposed) return;

    isBusy.value = true;
    lastErrorText.value = null;
    String? tempPath;
    final Stopwatch sw = Stopwatch()..start();

    try {
      final prepared = await _prepareSource(preset, mode);
      tempPath = prepared.tempPath;
      final MediaKind kind = await MediaInfo.probe(prepared.source);
      final MediaMetadata meta = await MediaInfo.read(prepared.source);
      sw.stop();
      if (_disposed) return;

      probedKind.value = kind;
      currentMetadata.value = meta;
      lastElapsedMs.value = sw.elapsedMilliseconds;
      lastByteLength.value = prepared.byteLength;
      totalInspections.value = totalInspections.value + 1;
      _appendLog(
        'read(${mode.label}: ${preset.badge}) -> kind=${kind.name} '
        '(${sw.elapsedMilliseconds} ms)',
      );
    } on MediaInfoError catch (error) {
      sw.stop();
      if (_disposed) return;
      currentMetadata.value = null;
      lastErrorText.value = '[${error.code}] ${error.message}';
      lastElapsedMs.value = sw.elapsedMilliseconds;
      _appendLog('MediaInfoError [${error.code}]: ${error.message}');
    } catch (error) {
      sw.stop();
      if (_disposed) return;
      currentMetadata.value = null;
      lastErrorText.value = error.toString();
      lastElapsedMs.value = sw.elapsedMilliseconds;
      _appendLog('Unexpected error: $error');
    } finally {
      if (tempPath != null) {
        await deleteTempFileIfExists(tempPath);
      }
      if (!_disposed) {
        isBusy.value = false;
      }
    }
  }

  /// Explicitly invokes a single typed API (`probe`, `readImage`, `readAv`, or
  /// `readMotionPhoto`) against the currently selected sample.
  Future<void> runTypedApi(String apiName) async {
    final SampleMediaPreset preset = selectedPreset.value;
    final SourceDeliveryMode mode = sourceMode.value;
    if (_disposed) return;

    isBusy.value = true;
    lastErrorText.value = null;
    String? tempPath;
    final Stopwatch sw = Stopwatch()..start();

    try {
      final prepared = await _prepareSource(preset, mode);
      tempPath = prepared.tempPath;

      switch (apiName) {
        case 'probe':
          final MediaKind kind = await MediaInfo.probe(prepared.source);
          sw.stop();
          if (_disposed) return;
          probedKind.value = kind;
          lastElapsedMs.value = sw.elapsedMilliseconds;
          _appendLog(
            'MediaInfo.probe(${preset.badge}) -> ${kind.name} '
            '(${sw.elapsedMilliseconds} ms)',
          );
        case 'readImage':
          final ImageMetadata image = await MediaInfo.readImage(
            prepared.source,
          );
          sw.stop();
          if (_disposed) return;
          probedKind.value = MediaKind.image;
          currentMetadata.value = image;
          lastElapsedMs.value = sw.elapsedMilliseconds;
          _appendLog(
            'MediaInfo.readImage(${preset.badge}) -> ${image.size ?? "-"} '
            '(${sw.elapsedMilliseconds} ms)',
          );
        case 'readAv':
          final AvMetadata av = await MediaInfo.readAv(prepared.source);
          sw.stop();
          if (_disposed) return;
          probedKind.value = av is VideoMetadata
              ? MediaKind.video
              : MediaKind.audio;
          currentMetadata.value = av;
          lastElapsedMs.value = sw.elapsedMilliseconds;
          _appendLog(
            'MediaInfo.readAv(${preset.badge}) -> ${av.runtimeType} '
            '(${sw.elapsedMilliseconds} ms)',
          );
        case 'readMotionPhoto':
          final VideoMetadata clip = await MediaInfo.readMotionPhoto(
            prepared.source,
          );
          sw.stop();
          if (_disposed) return;
          probedKind.value = MediaKind.video;
          currentMetadata.value = clip;
          lastElapsedMs.value = sw.elapsedMilliseconds;
          _appendLog(
            'MediaInfo.readMotionPhoto(${preset.badge}) -> '
            'duration=${formatDuration(clip.duration)} '
            '(${sw.elapsedMilliseconds} ms)',
          );
      }
      if (!_disposed) {
        totalInspections.value = totalInspections.value + 1;
      }
    } on MediaInfoError catch (error) {
      sw.stop();
      if (_disposed) return;
      lastErrorText.value = '[${error.code}] ${error.message}';
      lastElapsedMs.value = sw.elapsedMilliseconds;
      _appendLog('$apiName -> MediaInfoError [${error.code}]: ${error.message}');
    } catch (error) {
      sw.stop();
      if (_disposed) return;
      lastErrorText.value = error.toString();
      lastElapsedMs.value = sw.elapsedMilliseconds;
      _appendLog('$apiName -> error: $error');
    } finally {
      if (tempPath != null) {
        await deleteTempFileIfExists(tempPath);
      }
      if (!_disposed) {
        isBusy.value = false;
      }
    }
  }

  /// Inspects either the synthetic Pixel Motion Photo or plain EXIF JPEG in the
  /// dedicated Motion Photo Lab tab.
  Future<void> inspectMotionPhotoSample({required bool useMotionSample}) async {
    if (_disposed) return;
    final String assetPath = useMotionSample
        ? 'assets/testdata/motion_photo_pixel_synth.jpg'
        : 'assets/testdata/exif.jpg';
    final MediaSource source = MediaSource.asset(assetPath);

    isBusy.value = true;
    motionTrailerMetadata.value = null;
    motionStatusMessage.value = null;

    try {
      final ImageMetadata cover = await MediaInfo.readImage(source);
      if (_disposed) return;
      motionCoverMetadata.value = cover;
      try {
        final VideoMetadata trailer = await MediaInfo.readMotionPhoto(source);
        if (_disposed) return;
        motionTrailerMetadata.value = trailer;
        motionStatusMessage.value =
            'Extracted embedded MP4 trailer: ${trailer.size ?? "-"}, '
            'duration ${formatDuration(trailer.duration)}.';
        _appendLog(
          'Motion Photo Lab ($assetPath): hasMotionPhoto=${cover.hasMotionPhoto}, '
          'trailer duration=${formatDuration(trailer.duration)}',
        );
      } on MediaInfoError catch (error) {
        if (_disposed) return;
        motionStatusMessage.value =
            'readMotionPhoto returned [${error.code}]: ${error.message}';
        _appendLog(
          'Motion Photo Lab ($assetPath): [${error.code}] ${error.message}',
        );
      }
      if (!_disposed) {
        totalInspections.value = totalInspections.value + 1;
      }
    } catch (error) {
      if (_disposed) return;
      motionStatusMessage.value = 'Error: $error';
      _appendLog('Motion Photo Lab error: $error');
    } finally {
      if (!_disposed) {
        isBusy.value = false;
      }
    }
  }

  /// Reads a user-entered local file path using `MediaSource.file`.
  Future<void> inspectCustomFilePath() async {
    if (_disposed) return;
    final String path = customPathController.text.trim();
    if (path.isEmpty) {
      _appendLog('Please enter a local file path first.');
      return;
    }

    isBusy.value = true;
    lastErrorText.value = null;
    final Stopwatch sw = Stopwatch()..start();
    try {
      final MediaSource source = MediaSource.file(path);
      final MediaKind kind = await MediaInfo.probe(source);
      final MediaMetadata meta = await MediaInfo.read(source);
      sw.stop();
      if (_disposed) return;
      probedKind.value = kind;
      currentMetadata.value = meta;
      lastElapsedMs.value = sw.elapsedMilliseconds;
      totalInspections.value = totalInspections.value + 1;
      _appendLog('Custom file read ($path) -> ${kind.name} (${sw.elapsedMilliseconds} ms)');
    } on MediaInfoError catch (error) {
      sw.stop();
      if (_disposed) return;
      lastErrorText.value = '[${error.code}] ${error.message}';
      lastElapsedMs.value = sw.elapsedMilliseconds;
      _appendLog('Custom file [$path] -> [${error.code}] ${error.message}');
    } catch (error) {
      sw.stop();
      if (_disposed) return;
      lastErrorText.value = error.toString();
      lastElapsedMs.value = sw.elapsedMilliseconds;
      _appendLog('Custom file error: $error');
    } finally {
      if (!_disposed) {
        isBusy.value = false;
      }
    }
  }

  /// Runs the structured error-code verification suite.
  Future<void> runErrorMatrix() async {
    if (_disposed) return;
    isBusy.value = true;
    final List<ErrorProbeResult> results = <ErrorProbeResult>[];

    Future<void> verifyCase({
      required String title,
      required List<String> expectedCodes,
      required Future<void> Function() action,
    }) async {
      try {
        await action();
        results.add(
          ErrorProbeResult(
            title: title,
            expectedCodes: expectedCodes,
            actualCode: 'NO_ERROR',
            message: 'Expected MediaInfoError but call succeeded.',
            passed: false,
          ),
        );
      } on MediaInfoError catch (error) {
        results.add(
          ErrorProbeResult(
            title: title,
            expectedCodes: expectedCodes,
            actualCode: error.code,
            message: error.message,
            passed: expectedCodes.contains(error.code),
          ),
        );
      } catch (error) {
        results.add(
          ErrorProbeResult(
            title: title,
            expectedCodes: expectedCodes,
            actualCode: error.runtimeType.toString(),
            message: error.toString(),
            passed: false,
          ),
        );
      }
    }

    await verifyCase(
      title: 'readImage(MP4) -> wrongKind',
      expectedCodes: const <String>[MediaInfoError.codeWrongKind],
      action: () => MediaInfo.readImage(
        const MediaSource.asset('assets/testdata/clip.mp4'),
      ),
    );
    await verifyCase(
      title: 'readAv(JPEG) -> wrongKind',
      expectedCodes: const <String>[MediaInfoError.codeWrongKind],
      action: () => MediaInfo.readAv(
        const MediaSource.asset('assets/testdata/exif.jpg'),
      ),
    );
    await verifyCase(
      title: 'readMotionPhoto(plain JPEG) -> trackNotFound',
      expectedCodes: const <String>[MediaInfoError.codeTrackNotFound],
      action: () => MediaInfo.readMotionPhoto(
        const MediaSource.asset('assets/testdata/exif.jpg'),
      ),
    );
    await verifyCase(
      title: 'read(garbage bytes) -> unsupportedFormat / malformed',
      expectedCodes: const <String>[
        MediaInfoError.codeUnsupportedFormat,
        MediaInfoError.codeMalformed,
      ],
      action: () => MediaInfo.read(
        MediaSource.bytes(Uint8List.fromList(const <int>[1, 2, 3, 4])),
      ),
    );
    if (!kIsWeb) {
      await verifyCase(
        title: 'probe(missing file) -> notFound / io',
        expectedCodes: const <String>[
          MediaInfoError.codeNotFound,
          MediaInfoError.codeIo,
        ],
        action: () => MediaInfo.probe(
          const MediaSource.file('/tmp/xhmi_does_not_exist_workbench'),
        ),
      );
    }

    if (_disposed) return;
    errorMatrixResults.value = results;
    final int passed = results.where((r) => r.passed).length;
    _appendLog('Error matrix finished: $passed/${results.length} passed.');
    isBusy.value = false;
  }

  /// Runs `probe` + `read` sequentially across all 7 bundled samples.
  Future<void> runBatchMatrix() async {
    if (_disposed) return;
    isBusy.value = true;
    final List<BatchMatrixEntry> entries = <BatchMatrixEntry>[];
    final Stopwatch totalSw = Stopwatch()..start();

    for (final SampleMediaPreset preset in kSampleMediaPresets) {
      final Stopwatch sw = Stopwatch()..start();
      try {
        final MediaSource source = MediaSource.asset(preset.assetPath);
        final MediaKind kind = await MediaInfo.probe(source);
        final MediaMetadata meta = await MediaInfo.read(source);
        sw.stop();
        entries.add(
          BatchMatrixEntry(
            preset: preset,
            probedKind: kind,
            metadata: meta,
            elapsedMs: sw.elapsedMilliseconds,
          ),
        );
      } on MediaInfoError catch (error) {
        sw.stop();
        entries.add(
          BatchMatrixEntry(
            preset: preset,
            probedKind: null,
            metadata: null,
            elapsedMs: sw.elapsedMilliseconds,
            error: '[${error.code}] ${error.message}',
          ),
        );
      } catch (error) {
        sw.stop();
        entries.add(
          BatchMatrixEntry(
            preset: preset,
            probedKind: null,
            metadata: null,
            elapsedMs: sw.elapsedMilliseconds,
            error: error.toString(),
          ),
        );
      }
    }

    totalSw.stop();
    if (_disposed) return;
    batchResults.value = entries;
    totalInspections.value = totalInspections.value + entries.length;
    final int ok = entries.where((e) => e.isSuccess).length;
    _appendLog(
      'Batch matrix completed: $ok/${entries.length} succeeded '
      'in ${totalSw.elapsedMilliseconds} ms.',
    );
    isBusy.value = false;
  }
}
