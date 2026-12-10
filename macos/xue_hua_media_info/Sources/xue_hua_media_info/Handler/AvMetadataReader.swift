import AVFoundation
import CoreGraphics
import CoreMedia
import Foundation

/// Reads audio and video container metadata via AVFoundation with WAVE fallback.
/// 通过 AVFoundation 与 WAVE 回退读取音视频容器元数据。
internal enum AvMetadataReader {
  static func read(
    source: MediaSourceMessage,
    data: Data,
    loader: MediaSourceLoader
  ) throws -> MediaMetadataMessage {
    let url = try loader.fileURL(for: source, data: data)
    defer {
      if source.kind == .bytes {
        try? FileManager.default.removeItem(at: url)
      }
    }
    let asset = AVURLAsset(url: url)
    try loadAssetKeys(asset, keys: ["duration", "tracks", "commonMetadata"])

    let durationSeconds = CMTimeGetSeconds(asset.duration)
    var durationMs: Int64? =
      durationSeconds.isFinite && durationSeconds > 0
      ? Int64((durationSeconds * 1000).rounded()) : nil
    if durationMs == nil,
      let wav = WavFormatParser.parse(
        data.count >= 12 ? data : (try? Data(contentsOf: url)) ?? Data())
    {
      durationMs = wav.durationMs
    }

    let make = firstMetadataString(asset, identifier: .quickTimeMetadataMake)
    let model = firstMetadataString(asset, identifier: .quickTimeMetadataModel)
    let gps = Iso6709Parser.parse(
      firstMetadataString(asset, identifier: .quickTimeMetadataLocationISO6709))

    if let video = asset.tracks(withMediaType: .video).first {
      let transformed = video.naturalSize.applying(video.preferredTransform)
      let width = Int64(abs(transformed.width).rounded())
      let height = Int64(abs(transformed.height).rounded())
      let rotation = rotationDegrees(from: video.preferredTransform)
      let bitrate = Int64(video.estimatedDataRate.rounded())
      let message = VideoMetadataMessage(
        durationMs: durationMs,
        size: width > 0 && height > 0 ? PixelSizeMessage(width: width, height: height) : nil,
        bitrate: bitrate > 0 ? bitrate : nil,
        rotationDegrees: rotation,
        make: make,
        model: model,
        gps: gps,
        extraTags: []
      )
      return MediaMetadataMessage(kind: .video, image: nil, video: message, audio: nil)
    }

    guard let audioTrack = asset.tracks(withMediaType: .audio).first else {
      throw MediaErrorMapper.fail("trackNotFound", "No video or audio track.")
    }
    var sampleRate: Int64?
    var channelCount: Int64?
    if let desc = audioTrack.formatDescriptions.first {
      let cm = desc as! CMFormatDescription
      if let asbd = CMAudioFormatDescriptionGetStreamBasicDescription(cm)?.pointee {
        if asbd.mSampleRate > 0 {
          sampleRate = Int64(asbd.mSampleRate.rounded())
        }
        if asbd.mChannelsPerFrame > 0 {
          channelCount = Int64(asbd.mChannelsPerFrame)
        }
      }
    }
    if sampleRate == nil || channelCount == nil,
      let wav = WavFormatParser.parse(
        data.count >= 12 ? data : (try? Data(contentsOf: url)) ?? Data())
    {
      if sampleRate == nil { sampleRate = wav.sampleRate }
      if channelCount == nil { channelCount = wav.channelCount }
      if durationMs == nil { durationMs = wav.durationMs }
    }
    if sampleRate == nil {
      let rate = audioTrack.naturalTimeScale
      if rate > 0 { sampleRate = Int64(rate) }
    }
    let bitrate = Int64(audioTrack.estimatedDataRate.rounded())
    let message = AudioMetadataMessage(
      durationMs: durationMs,
      bitrate: bitrate > 0 ? bitrate : nil,
      sampleRate: sampleRate,
      channelCount: channelCount,
      make: make,
      model: model,
      gps: gps,
      extraTags: []
    )
    return MediaMetadataMessage(kind: .audio, image: nil, video: nil, audio: message)
  }

  private static func loadAssetKeys(_ asset: AVAsset, keys: [String]) throws {
    let group = DispatchGroup()
    group.enter()
    asset.loadValuesAsynchronously(forKeys: keys) { group.leave() }
    if group.wait(timeout: .now() + 10) == .timedOut {
      asset.cancelLoading()
      throw MediaErrorMapper.fail("io", "Timed out loading media metadata.")
    }
    for key in keys {
      var error: NSError?
      let status = asset.statusOfValue(forKey: key, error: &error)
      if status == .failed {
        throw MediaErrorMapper.fail(
          "unsupportedFormat",
          error?.localizedDescription ?? "AVAsset failed to load \(key).")
      }
    }
  }

  private static func firstMetadataString(_ asset: AVAsset, identifier: AVMetadataIdentifier)
    -> String?
  {
    AVMetadataItem.metadataItems(from: asset.metadata, filteredByIdentifier: identifier).first?
      .stringValue
  }

  private static func rotationDegrees(from transform: CGAffineTransform) -> Int64 {
    let angle = atan2(transform.b, transform.a) * 180 / .pi
    let normalized = ((Int(angle.rounded()) % 360) + 360) % 360
    switch normalized {
    case 45..<135: return 90
    case 135..<225: return 180
    case 225..<315: return 270
    default: return 0
    }
  }
}
