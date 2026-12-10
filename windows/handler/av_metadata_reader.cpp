#include "av_metadata_reader.h"

#include <mfapi.h>
#include <mfidl.h>
#include <mfreadwrite.h>
#include <objidl.h>
#include <shlwapi.h>
#include <windows.h>
#include <wrl/client.h>

#include <optional>
#include <utility>

#include "../models/av_extras.h"
#include "../models/media_exception.h"
#include "../parser/mp4_extras_parser.h"
#include "../source/media_source_loader.h"
#include "../source/utf_convert.h"

#if defined(__MINGW32__) && !defined(_MSC_VER)
extern "C" HRESULT WINAPI MFCreateMFByteStreamOnStream(
    IStream* pStream, IMFByteStream** ppByteStream);
#endif

using Microsoft::WRL::ComPtr;

namespace xue_hua_media_info_windows {
namespace {

template <typename T>
void ApplyAvExtras(T& message, const AvExtras& extras) {
  if (extras.make) {
    message.set_make(*extras.make);
  }
  if (extras.model) {
    message.set_model(*extras.model);
  }
  if (extras.lat && extras.lng) {
    if (extras.alt) {
      const double alt = *extras.alt;
      message.set_gps(GpsLocationMessage(*extras.lat, *extras.lng, &alt));
    } else {
      message.set_gps(GpsLocationMessage(*extras.lat, *extras.lng));
    }
  }
}

MediaMetadataMessage ReadFromReader(IMFSourceReader* reader,
                                    const AvExtras& extras) {
  std::optional<int64_t> duration_ms;
  PROPVARIANT dur;
  PropVariantInit(&dur);
  if (SUCCEEDED(reader->GetPresentationAttribute(
          static_cast<DWORD>(MF_SOURCE_READER_MEDIASOURCE), MF_PD_DURATION,
          &dur)) &&
      dur.vt == VT_UI8) {
    duration_ms = static_cast<int64_t>(dur.uhVal.QuadPart / 10000);
  }
  PropVariantClear(&dur);

  ComPtr<IMFMediaType> video_type;
  const bool has_video = SUCCEEDED(reader->GetCurrentMediaType(
      static_cast<DWORD>(MF_SOURCE_READER_FIRST_VIDEO_STREAM), &video_type));
  ComPtr<IMFMediaType> audio_type;
  reader->GetCurrentMediaType(
      static_cast<DWORD>(MF_SOURCE_READER_FIRST_AUDIO_STREAM), &audio_type);

  if (has_video) {
    UINT32 w = 0, h = 0;
    MFGetAttributeSize(video_type.Get(), MF_MT_FRAME_SIZE, &w, &h);
    UINT32 bitrate = 0;
    video_type->GetUINT32(MF_MT_AVG_BITRATE, &bitrate);
    UINT32 mf_rot = 0;
    int64_t rotation = extras.rotation.value_or(0);
    if (SUCCEEDED(video_type->GetUINT32(MF_MT_VIDEO_ROTATION, &mf_rot))) {
      rotation = mf_rot;
    }
    if (rotation % 180 == 90) {
      std::swap(w, h);
    }
    VideoMetadataMessage video(flutter::EncodableList{});
    if (duration_ms) video.set_duration_ms(*duration_ms);
    if (w > 0 && h > 0) {
      video.set_size(PixelSizeMessage(w, h));
    }
    if (bitrate > 0) video.set_bitrate(bitrate);
    video.set_rotation_degrees(rotation);
    ApplyAvExtras(video, extras);
    MediaMetadataMessage message(MediaKindMessage::kVideo);
    message.set_video(video);
    return message;
  }

  if (!audio_type) {
    MediaException::Throw("trackNotFound", "No video or audio track.");
  }
  AudioMetadataMessage audio(flutter::EncodableList{});
  if (duration_ms) audio.set_duration_ms(*duration_ms);
  UINT32 rate = 0, channels = 0, bitrate = 0;
  audio_type->GetUINT32(MF_MT_AUDIO_SAMPLES_PER_SECOND, &rate);
  audio_type->GetUINT32(MF_MT_AUDIO_NUM_CHANNELS, &channels);
  audio_type->GetUINT32(MF_MT_AUDIO_AVG_BYTES_PER_SECOND, &bitrate);
  if (rate > 0) audio.set_sample_rate(rate);
  if (channels > 0) audio.set_channel_count(channels);
  if (bitrate > 0) audio.set_bitrate(bitrate * 8);
  ApplyAvExtras(audio, extras);
  MediaMetadataMessage message(MediaKindMessage::kAudio);
  message.set_audio(audio);
  return message;
}

}  // namespace

MediaMetadataMessage AvMetadataReader::ReadFromFile(const std::wstring& path) {
  ComPtr<IMFSourceReader> reader;
  const HRESULT hr =
      MFCreateSourceReaderFromURL(path.c_str(), nullptr, &reader);
  if (FAILED(hr)) {
    MediaException::Throw("unsupportedFormat",
                          "Media Foundation could not open the container.");
  }
  return ReadFromReader(reader.Get(), Mp4ExtrasParser::ParseFromPath(path));
}

MediaMetadataMessage AvMetadataReader::ReadFromMemory(
    const std::vector<uint8_t>& data) {
  ComPtr<IStream> stream;
  stream.Attach(SHCreateMemStream(data.data(), static_cast<UINT>(data.size())));
  if (!stream) {
    MediaException::Throw("io", "Unable to wrap bytes as IStream.");
  }
  ComPtr<IMFByteStream> byte_stream;
  if (FAILED(MFCreateMFByteStreamOnStream(stream.Get(), &byte_stream))) {
    MediaException::Throw("unsupportedFormat",
                          "Unable to create IMFByteStream from IStream.");
  }
  ComPtr<IMFSourceReader> reader;
  if (FAILED(MFCreateSourceReaderFromByteStream(byte_stream.Get(), nullptr,
                                                &reader))) {
    MediaException::Throw("unsupportedFormat",
                          "Media Foundation could not open the container.");
  }
  return ReadFromReader(reader.Get(),
                        Mp4ExtrasParser::Parse(data.data(), data.size()));
}

MediaMetadataMessage AvMetadataReader::Read(const MediaSourceMessage& source,
                                            const std::wstring& assets_dir) {
  switch (source.kind()) {
    case SourceKindMessage::kFile:
      if (!source.uri()) {
        MediaException::Throw("notFound", "Missing path.");
      }
      return ReadFromFile(UtfConvert::Utf8ToWide(*source.uri()));
    case SourceKindMessage::kAsset: {
      if (!source.uri()) {
        MediaException::Throw("notFound", "Missing asset key.");
      }
      return ReadFromFile(
          MediaSourceLoader::AssetFullPath(assets_dir, *source.uri()));
    }
    case SourceKindMessage::kBytes:
      if (!source.bytes()) {
        MediaException::Throw("notFound", "Missing byte payload.");
      }
      return ReadFromMemory(*source.bytes());
  }
  MediaException::Throw("unsupported", "Unknown source kind.");
}

}  // namespace xue_hua_media_info_windows
