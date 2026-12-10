import 'dart:typed_data';

/// Stub for platforms without `dart:io` (Web).
Future<String> writeTempSampleFile(String fileName, Uint8List bytes) {
  throw UnsupportedError('Temp File mode is not available on Web.');
}

/// No-op on Web.
Future<void> deleteTempFileIfExists(String path) async {}
