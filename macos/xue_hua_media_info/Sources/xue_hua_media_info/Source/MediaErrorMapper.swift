import Foundation

/// Maps platform errors into structured [PigeonError] instances.
/// 将平台错误映射为结构化 [PigeonError] 实例。
internal enum MediaErrorMapper {
  static func fail(_ code: String, _ message: String) -> PigeonError {
    PigeonError(code: code, message: message, details: nil)
  }

  static func mapIOError(_ error: Error, path: String) -> PigeonError {
    let ns = error as NSError
    if ns.domain == NSCocoaErrorDomain
      && (ns.code == NSFileNoSuchFileError || ns.code == NSFileReadNoSuchFileError)
    {
      return fail("notFound", "File not found: \(path)")
    }
    if ns.domain == NSPOSIXErrorDomain && ns.code == Int(ENOENT) {
      return fail("notFound", "File not found: \(path)")
    }
    if !FileManager.default.fileExists(atPath: path) {
      return fail("notFound", "File not found: \(path)")
    }
    return fail("io", ns.localizedDescription)
  }
}
