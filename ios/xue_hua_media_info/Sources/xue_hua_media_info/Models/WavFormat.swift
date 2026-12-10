import Foundation

/// Parsed RIFF/WAVE format and optional duration metadata.
/// 解析后的 RIFF/WAVE 音频格式与可选时长元数据。
internal struct WavFormat {
  let sampleRate: Int64
  let channelCount: Int64
  let durationMs: Int64?
}
