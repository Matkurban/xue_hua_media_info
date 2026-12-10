## 2.3.0

- **Web / Dart**: Fix 64-bit MP4 `largesize` box header offset calculation, `boxSize == 0` open-ended box handling, and Web JS `<< 32` truncation in 64-bit box/duration arithmetic; compute `_TiffIfd` pixel size after merging Exif Sub-IFD (`0x8769`) so Exif-only JPEGs resolve `PixelXDimension`/`PixelYDimension`.
- **Android**: Close `AssetInputStream` in `openExif`; fix `loadPrefix` empty-file zero-buffer return and short-read loop; add negative `position` and non-positive `size` guards in `ByteArrayMediaDataSource.readAt`; fix `WaveAudioParser` chunk size integer overflow and infinite loop on malformed WAVs; replace deprecated `ExifInterface.getLatLong(FloatArray)` with `ExifInterface.latLong`.
- **iOS & macOS**: Allow optional trailing `/` in ISO-6709 GPS coordinates; apply RIFF word alignment in `WavFormatParser` and make `WavFormat.durationMs` nullable when `data`/`byteRate` is absent; cancel `AVAsset` loading and throw `io` error when `loadAssetKeys` times out.
- **Windows**: Validate `largesize` read length and box size bounds in `Mp4ExtrasParser::ParseFromPath` to prevent infinite loops on malformed MP4s; fix 32-bit unsigned addition overflow in `ReadIfd` and PNG chunk length checks; track `MFStartup` success before calling `MFShutdown` and guard `npos` in `RegisterWithRegistrar`; use standard C++17 `std::filesystem::path` for wide-path file streams.
- **Linux**: Add RAII `TempFileGuard` to prevent temporary file leaks on error paths and loop `write()` to handle partial writes/`EINTR`; fix 32-bit unsigned addition overflow in `ReadIfd` and PNG chunk length checks; guard null `uri` in `MediaSourceLoader::ResolveFilePath`, remove deprecated `xue_hua_media_info_linux_plugin_private.h`, and fix unused-parameter warning in `xue_hua_media_info_linux_plugin_init`.
- **Native Architecture**: Refactor Android, iOS, macOS, Windows, and Linux native implementations into layered `models`/`source`/`parser`/`handler` directories following strict single-file-single-type rules while keeping all public APIs and Pigeon contracts 100% backward compatible.

## 2.2.1

- Fix iOS TestFlight / Xcode Archive (and macOS Release) Pigeon Swift FFI runtime failures (`dlsym(RTLD_DEFAULT, ...): symbol not found`) where Xcode's default `STRIP_STYLE = all` stripped statically linked `*_objc_gen/*.m` C trampoline symbols from `Runner`.
- Package `*_objc_gen/*.m` as a dedicated `DynamicLoadingBundled` Dart Native Code Asset (`hook/build.dart`) bound via `@ffi.DefaultAsset('package:xue_hua_media_info/xue_hua_media_info_objc_gen.dylib')`, and remove duplicate static compilation from `Package.swift` and `*.podspec` (zero host-app Xcode configuration required).
- Fix analyzer warnings in generated JNI/native-interop bindings and keep `tool/generate_pigeon.dart` preserving `@ffi.DefaultAsset` and ignore directives across regenerations.

## 2.2.0

- Migrate Pigeon to `30.0.2` and enable Pigeon Native Interop:
  - Swift FFI on iOS and macOS (`SwiftOptions(useFfi: true, ffiModuleName: 'xue_hua_media_info')`)
  - Kotlin JNI on Android (`KotlinOptions(useJni: true, appDirectory: 'example')`) with `consumer-rules.pro` ProGuard/R8 rules
  - Retain Pigeon `BasicMessageChannel` path on Windows and Linux, and pure Dart on Web
- Remove `plugin_platform_interface` dependency; `XueHuaMediaInfoPlatform` is now a plain abstract interface.
- Split `darwin/` into separate `ios/` (`XueHuaMediaInfoIosPlugin`) and `macos/` (`XueHuaMediaInfoMacosPlugin`) implementations with CocoaPods and SwiftPM support.
- Add `tool/generate_pigeon.dart` to regenerate Pigeon bindings and sync Objective-C FFI glue for both `ios/` and `macos/`.

## 2.1.7

- Update pigeon to `29.2.0`.
- Update Android Gradle Plugin to `9.1.1`.

## 2.1.6

- Example: expand iOS `integration_test` source-matrix coverage and add official `flutter drive` `test_driver`; verified on ios17/ios18/ios26/ios27 simulators with `flutter analyze` 0 issues and zero Xcode/native compile warnings.

## 2.1.5

- Android: sniff RIFF/WAVE and ID3/MP3 by magic for `BytesSource`; parse `GCamera:MotionPhotoOffset` for modern Pixel motion photos; parse WAVE `fmt`/`data` for duration/sampleRate/channelCount when MediaMetadataRetriever omits them (parity with Linux/Windows/Darwin/Web).

## 2.1.4

- Darwin (iOS/macOS): sniff RIFF/WAVE and ID3/MP3 by magic for `BytesSource`; parse `GCamera:MotionPhotoOffset`; map missing-file `NSError` to `notFound`/`io`; load AVAsset keys and WAVE fmt for duration/sampleRate/channelCount; choose temp-file suffix by content.

## 2.1.3

- Windows: re-enable C++ exceptions for the plugin (`_HAS_EXCEPTIONS=1`) and return explicit `FlutterError` details so Pigeon error replies decode as `MediaInfoError` instead of `FormatException`.
- Windows: do not fail `readImage` when WIC cannot decode Exif-only / Motion Photo JPEG stubs; fall back to IFD0 ImageWidth/Length and Exif PixelX/YDimension for size (parity with Linux metadata-only path).

## 2.1.2

- Windows: bump googletest so CMake >= 4 can configure the example; sniff RIFF/WAVE (and ID3/MP3) by magic bytes for `BytesSource`; parse `GCamera:MotionPhotoOffset` for modern Pixel motion photos.
- Example: silence Flutter beta-only `package:flutter/material.dart` deprecation info so `flutter analyze` stays clean without breaking stable Flutter.

## 2.1.1

- Fix Linux build after the 2.1.0 monolith collapse: Pigeon C enums are now `XUE_HUA_MEDIA_INFO_*` (not `..._PLATFORM_INTERFACE_*`), and bump googletest so CMake >= 4 can configure the example.
- Linux/Web: detect RIFF/WAVE (and ID3/MP3 frames) as audio by magic bytes so `BytesSource` works without a file extension; parse `GCamera:MotionPhotoOffset` for modern Pixel motion photos; pick a sensible temp-file suffix for GStreamer.
- Example: use a real PNG sample with tEXt, expand Linux `integration_test` coverage (image/video/audio/EXIF/GPS/motion photo/error paths).

## 2.1.0

- Ship as one Flutter plugin package. Platform implementations, the platform interface, and the Web plugin now live in `xue_hua_media_info` instead of separate endorsed packages.
- Public Dart API is unchanged. Import `package:xue_hua_media_info/xue_hua_media_info.dart` as before. `XueHuaMediaInfoPlatform` is exported from that library; the method channel is `package:xue_hua_media_info/xue_hua_media_info_method_channel.dart`.
- Regenerate Pigeon bindings with pigeon 29.0.11. Channel names now use the prefix `dev.flutter.pigeon.xue_hua_media_info`.

## 2.0.7

- Depend on `xue_hua_media_info_android` 2.0.4. The Android implementation and the example use Android Gradle Plugin 9.1.0, Gradle 9.3.1, and Kotlin 2.4.0.

## 2.0.6

- Depend on `xue_hua_media_info_android` 2.0.3 and `xue_hua_media_info_darwin` 2.0.2 so Android, iOS, and macOS implement the Pigeon 29 suspend/async Host APIs.

## 2.0.5

- Update `xue_hua_media_info_platform_interface` version.

## 2.0.4

- Depend on `xue_hua_media_info_windows` 2.0.1 (MSVC compile fix). 2.0.3 still resolved `^2.0.0` because the Windows 2.0.2 commit had not been merged when 2.0.3 was published.

## 2.0.3

- Ship the `xue_hua_media_info-read` package skill (`skills/`) so agents can install it with `dart run skills@ get`.

## 2.0.2

- Depend on `xue_hua_media_info_windows` 2.0.1, which fixes MSVC compile errors on Windows.

## 2.0.1

- Align the example Android build with Gradle 8.14.5 and Android Gradle Plugin 8.13.2.

## 2.0.0

Complete rewrite as a federated plugin with fully native implementations.

- **BREAKING**: the Rust (`flutter_rust_bridge` + `nom-exif`) engine is removed.
- New `MediaInfo` API: `read` / `readImage` / `readAv` / `probe` / `readMotionPhoto` with sealed `MediaMetadata` results.
- First-class fields (`PixelSize`, `GpsLocation`, `pngText`) instead of tag soup.
- New Web platform support.
- Structured `MediaInfoError` with stable string codes.
