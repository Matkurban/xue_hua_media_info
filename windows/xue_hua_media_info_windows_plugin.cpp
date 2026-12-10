#include "xue_hua_media_info_windows_plugin.h"

#include <mfapi.h>
#include <windows.h>

#include <functional>
#include <memory>
#include <string>
#include <utility>
#include <vector>

#include "handler/av_metadata_reader.h"
#include "handler/image_metadata_reader.h"
#include "models/media_exception.h"
#include "parser/media_kind_sniffer.h"
#include "parser/motion_photo_parser.h"
#include "source/media_source_loader.h"

#ifdef _MSC_VER
#pragma comment(lib, "windowscodecs.lib")
#pragma comment(lib, "mfplat.lib")
#pragma comment(lib, "mfreadwrite.lib")
#pragma comment(lib, "mfuuid.lib")
#pragma comment(lib, "ole32.lib")
#pragma comment(lib, "shlwapi.lib")
#endif

namespace xue_hua_media_info_windows {
using ::flutter::EncodableValue;

namespace {

template <typename T>
void Reply(const std::function<void(ErrorOr<T> reply)>& result,
           std::function<T()> body) {
  try {
    result(ErrorOr<T>(body()));
  } catch (const MediaException& error) {
    result(ErrorOr<T>(
        FlutterError(error.code(), error.message(), EncodableValue())));
  } catch (const std::exception& error) {
    result(ErrorOr<T>(
        FlutterError("malformed", std::string(error.what()), EncodableValue())));
  }
}

}  // namespace

void XueHuaMediaInfoWindowsPlugin::RegisterWithRegistrar(
    flutter::PluginRegistrarWindows* registrar) {
  wchar_t exe_path[MAX_PATH] = {};
  GetModuleFileNameW(nullptr, exe_path, MAX_PATH);
  std::wstring dir(exe_path);
  const size_t slash = dir.find_last_of(L"\\/");
  if (slash != std::wstring::npos) {
    dir = dir.substr(0, slash);
  }
  dir += L"\\data\\flutter_assets";
  auto plugin = std::make_unique<XueHuaMediaInfoWindowsPlugin>(std::move(dir));
  MediaInfoHostApi::SetUp(registrar->messenger(), plugin.get());
  registrar->AddPlugin(std::move(plugin));
}

XueHuaMediaInfoWindowsPlugin::XueHuaMediaInfoWindowsPlugin(
    std::wstring assets_dir)
    : assets_dir_(std::move(assets_dir)) {
  mf_started_ = SUCCEEDED(MFStartup(MF_VERSION));
}

XueHuaMediaInfoWindowsPlugin::~XueHuaMediaInfoWindowsPlugin() {
  if (mf_started_) {
    MFShutdown();
  }
}

void XueHuaMediaInfoWindowsPlugin::Read(
    const MediaSourceMessage& source,
    std::function<void(ErrorOr<MediaMetadataMessage> reply)> result) {
  Reply<MediaMetadataMessage>(result, [&] {
    const auto prefix = MediaSourceLoader::LoadPrefix(source, assets_dir_);
    const auto kind = MediaKindSniffer::Sniff(prefix, source.uri());
    if (kind == MediaKindMessage::kImage) {
      const auto data = MediaSourceLoader::LoadBytes(source, assets_dir_);
      MediaMetadataMessage message(MediaKindMessage::kImage);
      message.set_image(ImageMetadataReader::Read(data));
      return message;
    }
    return AvMetadataReader::Read(source, assets_dir_);
  });
}

void XueHuaMediaInfoWindowsPlugin::ReadImage(
    const MediaSourceMessage& source,
    std::function<void(ErrorOr<ImageMetadataMessage> reply)> result) {
  Reply<ImageMetadataMessage>(result, [&] {
    const auto prefix = MediaSourceLoader::LoadPrefix(source, assets_dir_);
    if (MediaKindSniffer::Sniff(prefix, source.uri()) !=
        MediaKindMessage::kImage) {
      MediaException::Throw("wrongKind", "Source is not an image.");
    }
    return ImageMetadataReader::Read(
        MediaSourceLoader::LoadBytes(source, assets_dir_));
  });
}

void XueHuaMediaInfoWindowsPlugin::ReadAv(
    const MediaSourceMessage& source,
    std::function<void(ErrorOr<MediaMetadataMessage> reply)> result) {
  Reply<MediaMetadataMessage>(result, [&] {
    const auto prefix = MediaSourceLoader::LoadPrefix(source, assets_dir_);
    if (MediaKindSniffer::Sniff(prefix, source.uri()) ==
        MediaKindMessage::kImage) {
      MediaException::Throw("wrongKind",
                            "Source is an image, not an AV container.");
    }
    return AvMetadataReader::Read(source, assets_dir_);
  });
}

void XueHuaMediaInfoWindowsPlugin::Probe(
    const MediaSourceMessage& source,
    std::function<void(ErrorOr<MediaKindMessage> reply)> result) {
  Reply<MediaKindMessage>(result, [&] {
    return MediaKindSniffer::Sniff(
        MediaSourceLoader::LoadPrefix(source, assets_dir_), source.uri());
  });
}

void XueHuaMediaInfoWindowsPlugin::ReadMotionPhoto(
    const MediaSourceMessage& source,
    std::function<void(ErrorOr<VideoMetadataMessage> reply)> result) {
  Reply<VideoMetadataMessage>(result, [&] {
    const auto data = MediaSourceLoader::LoadBytes(source, assets_dir_);
    const auto offset = MotionPhotoParser::Offset(data);
    if (!offset) {
      MediaException::Throw("trackNotFound", "No embedded Motion Photo video.");
    }
    std::vector<uint8_t> embedded(data.begin() + *offset, data.end());
    MediaMetadataMessage parsed = AvMetadataReader::ReadFromMemory(embedded);
    if (!parsed.video()) {
      MediaException::Throw("trackNotFound",
                            "Embedded trailer is not a video.");
    }
    return *parsed.video();
  });
}

}  // namespace xue_hua_media_info_windows
