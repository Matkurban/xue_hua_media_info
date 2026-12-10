import FlutterMacOS
import Foundation

/// Loads media bytes, header prefixes, and temporary/resolved file URLs on macOS.
/// 在 macOS 上加载媒体字节、文件头前缀与解析/临时文件 URL。
internal struct MediaSourceLoader {
  static let headerBytes = 256

  private let registrar: FlutterPluginRegistrar

  init(registrar: FlutterPluginRegistrar) {
    self.registrar = registrar
  }

  func loadData(_ source: MediaSourceMessage) throws -> Data {
    switch source.kind {
    case .file:
      guard let uri = source.uri else { throw MediaErrorMapper.fail("notFound", "Missing path.") }
      do {
        return try Data(contentsOf: URL(fileURLWithPath: uri))
      } catch {
        throw MediaErrorMapper.mapIOError(error, path: uri)
      }
    case .bytes:
      guard let bytes = source.bytes else {
        throw MediaErrorMapper.fail("notFound", "Missing byte payload.")
      }
      return Data(bytes)
    case .asset:
      return try Data(contentsOf: resolveAsset(source))
    }
  }

  func loadPrefix(_ source: MediaSourceMessage, count: Int = headerBytes) throws -> Data {
    switch source.kind {
    case .file:
      guard let uri = source.uri else { throw MediaErrorMapper.fail("notFound", "Missing path.") }
      do {
        return try readPrefix(from: URL(fileURLWithPath: uri), count: count)
      } catch let error as PigeonError {
        throw error
      } catch {
        throw MediaErrorMapper.mapIOError(error, path: uri)
      }
    case .bytes:
      guard let bytes = source.bytes else {
        throw MediaErrorMapper.fail("notFound", "Missing byte payload.")
      }
      let data = Data(bytes)
      return data.count <= count ? data : Data(data.prefix(count))
    case .asset:
      return try readPrefix(from: resolveAsset(source), count: count)
    }
  }

  func fileURL(for source: MediaSourceMessage, data: Data) throws -> URL {
    switch source.kind {
    case .file:
      guard let uri = source.uri else { throw MediaErrorMapper.fail("notFound", "Missing path.") }
      return URL(fileURLWithPath: uri)
    case .asset:
      return try resolveAsset(source)
    case .bytes:
      let url = FileManager.default.temporaryDirectory.appendingPathComponent(
        UUID().uuidString + tempSuffix(for: data))
      try data.write(to: url)
      return url
    }
  }

  private func readPrefix(from url: URL, count: Int) throws -> Data {
    let handle = try FileHandle(forReadingFrom: url)
    defer { try? handle.close() }
    return handle.readData(ofLength: count)
  }

  private func resolveAsset(_ source: MediaSourceMessage) throws -> URL {
    guard let key = source.uri else {
      throw MediaErrorMapper.fail("notFound", "Missing asset key.")
    }
    // lookupKey is relative to the app bundle root (inside App.framework on macOS).
    // Do not use Bundle.main.path(forResource:), which only searches Contents/Resources.
    let lookup = registrar.lookupKey(forAsset: key)
    let path = (Bundle.main.bundlePath as NSString).appendingPathComponent(lookup)
    guard FileManager.default.fileExists(atPath: path) else {
      throw MediaErrorMapper.fail("notFound", "Asset not found: \(key)")
    }
    return URL(fileURLWithPath: path)
  }

  private func tempSuffix(for data: Data) -> String {
    let bytes = [UInt8](data.prefix(16))
    if bytes.count >= 12 {
      let riff = String(bytes[0..<4].map { Character(UnicodeScalar($0)) })
      let wave = String(bytes[8..<12].map { Character(UnicodeScalar($0)) })
      if riff == "RIFF" && wave == "WAVE" { return ".wav" }
    }
    if bytes.count >= 12 {
      let type = String(bytes[4..<8].map { Character(UnicodeScalar($0)) })
      if type == "ftyp" { return ".mp4" }
    }
    if bytes.count >= 3 && bytes[0] == 0x49 && bytes[1] == 0x44 && bytes[2] == 0x33 {
      return ".mp3"
    }
    if bytes.count >= 4 && bytes[0] == 0x1A && bytes[1] == 0x45 && bytes[2] == 0xDF
      && bytes[3] == 0xA3
    {
      return ".mkv"
    }
    if bytes.count >= 3 && bytes[0] == 0xFF && bytes[1] == 0xD8 { return ".jpg" }
    return ".mp4"
  }
}
