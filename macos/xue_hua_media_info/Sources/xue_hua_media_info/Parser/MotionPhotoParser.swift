import Foundation

/// Locates embedded Motion Photo MP4 trailer offset from XMP metadata.
/// 从 XMP 元数据定位动态照片内嵌 MP4 的起始偏移。
internal enum MotionPhotoParser {
  static func offset(_ data: Data) -> Int? {
    guard let xmp = extractXmp(data) else { return nil }
    let patterns = [
      #"GCamera:MicroVideoOffset\s*=\s*"(\d+)""#,
      #"MicroVideoOffset>\s*(\d+)"#,
      #"GCamera:MotionPhotoOffset\s*=\s*"(\d+)""#,
      #"MotionPhotoOffset\s*=\s*"(\d+)""#,
      #"MotionPhotoOffset>\s*(\d+)"#,
    ]
    for pattern in patterns {
      if let match = xmp.range(of: pattern, options: .regularExpression) {
        if let start = offsetFromEnd(dataCount: data.count, matched: String(xmp[match])) {
          return start
        }
      }
    }
    let isMotion = xmp.contains("MotionPhoto") || xmp.contains("MicroVideo")
    if isMotion,
      let match = xmp.range(of: #"Item:Length(?:="|>)\s*(\d+)"#, options: .regularExpression)
    {
      var last = match
      var search = match.upperBound..<xmp.endIndex
      while let next = xmp.range(
        of: #"Item:Length(?:="|>)\s*(\d+)"#, options: .regularExpression, range: search)
      {
        last = next
        search = next.upperBound..<xmp.endIndex
      }
      if let start = offsetFromEnd(dataCount: data.count, matched: String(xmp[last])) {
        return start
      }
    }
    return nil
  }

  private static func offsetFromEnd(dataCount: Int, matched: String) -> Int? {
    guard let digits = matched.split(whereSeparator: { !$0.isNumber }).last,
      let fromEnd = Int(digits)
    else {
      return nil
    }
    let start = dataCount - fromEnd
    if start > 0 && start < dataCount { return start }
    return nil
  }

  private static func extractXmp(_ data: Data) -> String? {
    guard let start = data.range(of: Data("<x:xmpmeta".utf8)),
      let end = data.range(
        of: Data("</x:xmpmeta>".utf8), options: [], in: start.lowerBound..<data.endIndex)
    else {
      return nil
    }
    let xmp = data[start.lowerBound..<end.upperBound]
    return String(data: xmp, encoding: .utf8) ?? String(data: xmp, encoding: .isoLatin1)
  }
}
