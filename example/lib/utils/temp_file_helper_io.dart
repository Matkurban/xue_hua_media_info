import 'dart:io';
import 'dart:typed_data';

/// Writes [bytes] to a unique file inside [Directory.systemTemp].
Future<String> writeTempSampleFile(String fileName, Uint8List bytes) async {
  final String safeName = fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
  final File file = File(
    '${Directory.systemTemp.path}/xhmi_example_'
    '${DateTime.now().microsecondsSinceEpoch}_$safeName',
  );
  await file.writeAsBytes(bytes, flush: true);
  return file.path;
}

/// Best-effort cleanup of a temporary sample file.
Future<void> deleteTempFileIfExists(String path) async {
  try {
    final File file = File(path);
    if (await file.exists()) {
      await file.delete();
    }
  } catch (_) {}
}
