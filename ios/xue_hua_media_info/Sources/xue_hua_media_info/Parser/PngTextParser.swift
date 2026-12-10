import Foundation

/// Extracts PNG tEXt chunks from raw image bytes.
/// 从原始图片字节中提取 PNG tEXt 文本块。
internal enum PngTextParser {
  static func parse(_ data: Data) -> [PngTextChunkMessage] {
    let bytes = [UInt8](data)
    guard bytes.count >= 8, bytes[0] == 0x89, bytes[1] == 0x50 else { return [] }
    var chunks: [PngTextChunkMessage] = []
    var offset = 8
    while offset + 12 <= bytes.count {
      let length = Int(
        UInt32(bytes[offset]) << 24 | UInt32(bytes[offset + 1]) << 16
          | UInt32(bytes[offset + 2]) << 8 | UInt32(bytes[offset + 3]))
      if length < 0 || length > bytes.count - offset - 12 { break }
      let type = String(bytes[(offset + 4)..<(offset + 8)].map { Character(UnicodeScalar($0)) })
      if type == "tEXt" {
        let payload = bytes[(offset + 8)..<(offset + 8 + length)]
        if let split = payload.firstIndex(of: 0), split > payload.startIndex {
          let key = String(payload[payload.startIndex..<split].map { Character(UnicodeScalar($0)) })
          let value = String(
            payload[payload.index(after: split)...].map { Character(UnicodeScalar($0)) })
          chunks.append(PngTextChunkMessage(key: key, value: value))
        }
      }
      if type == "IEND" { break }
      offset += 12 + length
    }
    return chunks
  }
}
