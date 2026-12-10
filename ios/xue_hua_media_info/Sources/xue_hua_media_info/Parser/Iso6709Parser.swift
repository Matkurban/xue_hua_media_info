import Foundation

/// Parses ISO-6709 GPS coordinate strings into [GpsLocationMessage].
/// 将 ISO-6709 坐标字符串解析为 [GpsLocationMessage]。
internal enum Iso6709Parser {
  static func parse(_ raw: String?) -> GpsLocationMessage? {
    guard let raw, !raw.isEmpty else { return nil }
    guard
      let regex = try? NSRegularExpression(
        pattern: #"([+-]\d+\.?\d*)([+-]\d+\.?\d*)([+-]\d+\.?\d*)?/?"#),
      let match = regex.firstMatch(in: raw, range: NSRange(raw.startIndex..., in: raw))
    else { return nil }
    func group(_ i: Int) -> Double? {
      let range = match.range(at: i)
      guard range.location != NSNotFound, let swift = Range(range, in: raw) else { return nil }
      return Double(raw[swift])
    }
    guard let lat = group(1), let lng = group(2) else { return nil }
    return GpsLocationMessage(latitude: lat, longitude: lng, altitudeMeters: group(3))
  }
}
