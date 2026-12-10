import Flutter
import Foundation

/// iOS implementation: ImageIO for still images, AVFoundation for AV, backed by Pigeon Swift FFI.
/// iOS 实现：图片走 ImageIO，音视频走 AVFoundation，通过 Pigeon Swift FFI 通信。
public final class XueHuaMediaInfoIosPlugin: NSObject, FlutterPlugin, MediaInfoHostApi {
  public static func register(with registrar: FlutterPluginRegistrar) {
    let plugin = XueHuaMediaInfoIosPlugin(registrar: registrar)
    MediaInfoHostApiSetup.register(api: plugin, registrar: registrar)
    registrar.publish(plugin)
  }

  private let loader: MediaSourceLoader

  init(registrar: FlutterPluginRegistrar) {
    self.loader = MediaSourceLoader(registrar: registrar)
  }

  public func detachFromEngine(for registrar: FlutterPluginRegistrar) {
    MediaInfoHostApiSetup.unregister(api: self, registrar: registrar)
  }

  func read(source: MediaSourceMessage) async throws -> MediaMetadataMessage {
    try await readOffMain {
      let prefix = try self.loader.loadPrefix(source)
      switch try MediaKindSniffer.sniff(prefix, uri: source.uri) {
      case .image:
        let data = try self.loader.loadData(source)
        let image = try ImageMetadataReader.read(from: data)
        return MediaMetadataMessage(kind: .image, image: image, video: nil, audio: nil)
      case .video, .audio:
        let data = source.kind == .bytes ? try self.loader.loadData(source) : Data()
        return try AvMetadataReader.read(source: source, data: data, loader: self.loader)
      }
    }
  }

  func readImage(source: MediaSourceMessage) async throws -> ImageMetadataMessage {
    try await readOffMain {
      let prefix = try self.loader.loadPrefix(source)
      let kind = try MediaKindSniffer.sniff(prefix, uri: source.uri)
      guard kind == .image else {
        throw MediaErrorMapper.fail("wrongKind", "Source is not an image.")
      }
      return try ImageMetadataReader.read(from: try self.loader.loadData(source))
    }
  }

  func readAv(source: MediaSourceMessage) async throws -> MediaMetadataMessage {
    try await readOffMain {
      let prefix = try self.loader.loadPrefix(source)
      let kind = try MediaKindSniffer.sniff(prefix, uri: source.uri)
      guard kind != .image else {
        throw MediaErrorMapper.fail("wrongKind", "Source is an image, not an AV container.")
      }
      let data = source.kind == .bytes ? try self.loader.loadData(source) : Data()
      return try AvMetadataReader.read(source: source, data: data, loader: self.loader)
    }
  }

  func probe(source: MediaSourceMessage) async throws -> MediaKindMessage {
    try await readOffMain {
      let data = try self.loader.loadPrefix(source)
      return try MediaKindSniffer.sniff(data, uri: source.uri)
    }
  }

  func readMotionPhoto(source: MediaSourceMessage) async throws -> VideoMetadataMessage {
    try await readOffMain {
      let data = try self.loader.loadData(source)
      guard let offset = MotionPhotoParser.offset(data), offset < data.count else {
        throw MediaErrorMapper.fail("trackNotFound", "No embedded Motion Photo video.")
      }
      let embedded = data.subdata(in: offset..<data.count)
      let result = try AvMetadataReader.read(
        source: MediaSourceMessage(kind: .bytes, uri: nil, bytes: [UInt8](embedded)),
        data: embedded,
        loader: self.loader)
      guard let video = result.video else {
        throw MediaErrorMapper.fail("trackNotFound", "Embedded trailer is not a video.")
      }
      return video
    }
  }

  /// Runs synchronous media reads off the calling thread/main actor.
  /// 把同步媒体读取放到调用线程与主线程之外的并发队列执行。
  private func readOffMain<T>(_ body: @escaping () throws -> T) async throws -> T {
    try await withCheckedThrowingContinuation { continuation in
      DispatchQueue.global(qos: .userInitiated).async {
        continuation.resume(with: Result(catching: body))
      }
    }
  }
}
