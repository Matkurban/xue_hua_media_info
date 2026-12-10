import Foundation

/// Parses RIFF/WAVE fmt and data chunks with RIFF word alignment.
/// 按 RIFF 字对齐规范解析 WAVE 的 fmt 与 data 块。
internal enum WavFormatParser {
  static func parse(_ data: Data) -> WavFormat? {
    let bytes = [UInt8](data)
    guard bytes.count >= 12 else { return nil }
    let riff = String(bytes[0..<4].map { Character(UnicodeScalar($0)) })
    let wave = String(bytes[8..<12].map { Character(UnicodeScalar($0)) })
    guard riff == "RIFF", wave == "WAVE" else { return nil }
    var offset = 12
    var sampleRate: Int64?
    var channels: Int64?
    var byteRate: Int64?
    var dataSize: Int64?
    while offset + 8 <= bytes.count {
      let type = String(bytes[offset..<(offset + 4)].map { Character(UnicodeScalar($0)) })
      let size =
        Int(bytes[offset + 4])
        | (Int(bytes[offset + 5]) << 8)
        | (Int(bytes[offset + 6]) << 16)
        | (Int(bytes[offset + 7]) << 24)
      if size < 0 || size > bytes.count - offset - 8 { break }
      if type == "fmt ", size >= 16 {
        channels = Int64(Int(bytes[offset + 10]) | (Int(bytes[offset + 11]) << 8))
        sampleRate = Int64(
          Int(bytes[offset + 12])
            | (Int(bytes[offset + 13]) << 8)
            | (Int(bytes[offset + 14]) << 16)
            | (Int(bytes[offset + 15]) << 24))
        byteRate = Int64(
          Int(bytes[offset + 16])
            | (Int(bytes[offset + 17]) << 8)
            | (Int(bytes[offset + 18]) << 16)
            | (Int(bytes[offset + 19]) << 24))
      } else if type == "data" {
        dataSize = Int64(size)
      }
      let padded = size + (size & 1)
      if padded > bytes.count - offset - 8 { break }
      offset += 8 + padded
    }
    guard let sampleRate, sampleRate > 0, let channels, channels > 0 else { return nil }
    let durationMs: Int64? =
      if let dataSize, let byteRate, byteRate > 0 {
        dataSize * 1000 / byteRate
      } else {
        nil
      }
    return WavFormat(sampleRate: sampleRate, channelCount: channels, durationMs: durationMs)
  }
}
