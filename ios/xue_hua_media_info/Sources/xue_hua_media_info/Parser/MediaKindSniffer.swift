import Foundation

/// Magic-byte and extension media kind detection.
/// 基于魔数与扩展名的媒体类型探测。
internal enum MediaKindSniffer {
  static func sniff(_ data: Data, uri: String?) throws -> MediaKindMessage {
    let name = uri?.lowercased() ?? ""
    if name.hasSuffix(".raf") || name.hasSuffix(".cr3") || name.hasSuffix(".iiq") {
      throw MediaErrorMapper.fail("unsupportedFormat", "RAW formats are not supported.")
    }
    let bytes = [UInt8](data.prefix(MediaSourceLoader.headerBytes))
    if bytes.count >= 15 {
      let sig = String(bytes[0..<15].map { Character(UnicodeScalar($0)) })
      if sig == "FUJIFILMCCD-RAW" {
        throw MediaErrorMapper.fail("unsupportedFormat", "Fujifilm RAF is not supported.")
      }
    }
    if bytes.count >= 3 && bytes[0] == 0xFF && bytes[1] == 0xD8 {
      return .image
    }
    if bytes.count >= 8 && bytes[0] == 0x89 && bytes[1] == 0x50 && bytes[2] == 0x4E
      && bytes[3] == 0x47
    {
      return .image
    }
    if bytes.count >= 4
      && ((bytes[0] == 0x49 && bytes[1] == 0x49) || (bytes[0] == 0x4D && bytes[1] == 0x4D))
    {
      let ascii = String(bytes.map { Character(UnicodeScalar($0)) })
      if ascii.contains("IIQ") || ascii.contains("Phase One") {
        throw MediaErrorMapper.fail("unsupportedFormat", "Phase One IIQ is not supported.")
      }
      return .image
    }
    if bytes.count >= 12 {
      let type = String(bytes[4..<8].map { Character(UnicodeScalar($0)) })
      if type == "ftyp" {
        let brand = String(bytes[8..<12].map { Character(UnicodeScalar($0)) })
        if brand.hasPrefix("crx") {
          throw MediaErrorMapper.fail("unsupportedFormat", "Canon CR3 is not supported.")
        }
        let imageBrands: Set<String> = ["heic", "heif", "mif1", "msf1", "avif", "avis"]
        return imageBrands.contains(brand) ? .image : .video
      }
    }
    if bytes.count >= 4 && bytes[0] == 0x1A && bytes[1] == 0x45 && bytes[2] == 0xDF
      && bytes[3] == 0xA3
    {
      return .video
    }
    if bytes.count >= 12 {
      let riff = String(bytes[0..<4].map { Character(UnicodeScalar($0)) })
      let wave = String(bytes[8..<12].map { Character(UnicodeScalar($0)) })
      if riff == "RIFF" && wave == "WAVE" {
        return .audio
      }
    }
    if bytes.count >= 3
      && ((bytes[0] == 0x49 && bytes[1] == 0x44 && bytes[2] == 0x33)
        || (bytes[0] == 0xFF && (bytes[1] & 0xE0) == 0xE0))
    {
      return .audio
    }
    if name.hasSuffix(".m4a") || name.hasSuffix(".aac") || name.hasSuffix(".mp3")
      || name.hasSuffix(".wav") || name.hasSuffix(".flac") || name.hasSuffix(".ogg")
    {
      return .audio
    }
    throw MediaErrorMapper.fail("unsupportedFormat", "Unrecognized media header.")
  }
}
