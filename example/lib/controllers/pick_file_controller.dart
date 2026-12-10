import 'package:flutter/foundation.dart';
import 'package:signal_wire/signal_wire.dart';
import 'package:xue_hua_file_operations/xue_hua_file_operations.dart';
import 'package:xue_hua_media_info/xue_hua_media_info.dart';

import '../constants/sample_presets.dart';
import '../models/media_detail_target.dart';

/// Page-scoped `signal_wire` controller for picking local media files via
/// `xue_hua_file_operations` and passing them to `xue_hua_media_info`.
class PickFileController extends WireController {
  late final FlutterSignal<bool> isPicking;
  late final FlutterSignal<String?> errorMessage;
  late final ListSignal<MediaDetailTarget> recentFiles;

  @override
  void onInit() {
    super.onInit();
    isPicking = createSignal<bool>(false);
    errorMessage = createSignal<String?>(null);
    recentFiles = createListSignal<MediaDetailTarget>(<MediaDetailTarget>[]);
  }

  /// Opens the native file/media picker and returns a [MediaDetailTarget], or
  /// `null` when the user cancels or an error occurs.
  Future<MediaDetailTarget?> pickFile(FileType type) async {
    if (isPicking.value) return null;
    isPicking.value = true;
    errorMessage.value = null;

    try {
      final PlatformFile? picked = await XueHuaFileOperations.instance.pickFile(
        type: type,
        withData: kIsWeb,
      );
      if (isClosed) return null;
      if (picked == null) {
        // Per xue_hua_file_operations skill: user cancel returns null.
        return null;
      }

      final String? path = picked.path;
      final MediaSource source;
      if (!kIsWeb && path != null && path.isNotEmpty) {
        source = MediaSource.file(path);
      } else if (picked.hasBytes && picked.bytes != null) {
        source = MediaSource.bytes(picked.bytes!);
      } else {
        errorMessage.value = '无法获取所选文件的路径或字节数据。';
        return null;
      }

      final MediaDetailTarget target = MediaDetailTarget(
        id: 'picked_${DateTime.now().microsecondsSinceEpoch}',
        title: picked.name,
        subtitle: (path != null && path.isNotEmpty)
            ? path
            : '内存字节 (${formatByteSize(picked.size)})',
        source: source,
        bytesPreview: (type == FileType.image && picked.hasBytes)
            ? picked.bytes
            : null,
        fileSizeBytes: picked.size > 0 ? picked.size : null,
      );

      recentFiles.insert(0, target);
      if (recentFiles.length > 20) {
        recentFiles.removeLast();
      }
      return target;
    } on FileOperationsException catch (error) {
      if (!isClosed) {
        errorMessage.value = '[${error.code.code}] ${error.message}';
      }
      return null;
    } catch (error) {
      if (!isClosed) {
        errorMessage.value = error.toString();
      }
      return null;
    } finally {
      if (!isClosed) {
        isPicking.value = false;
      }
    }
  }

  /// Clears the recent picked file history.
  void clearHistory() {
    recentFiles.clear();
    errorMessage.value = null;
  }
}
