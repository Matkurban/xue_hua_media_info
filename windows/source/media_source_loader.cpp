#include "media_source_loader.h"

#include <algorithm>
#include <filesystem>
#include <fstream>
#include <iterator>

#include "../models/media_exception.h"
#include "utf_convert.h"

namespace xue_hua_media_info_windows {

std::wstring MediaSourceLoader::AssetFullPath(const std::wstring& assets_dir,
                                              const std::string& uri) {
  std::wstring path = assets_dir + L"\\" + UtfConvert::Utf8ToWide(uri);
  for (auto& c : path) {
    if (c == L'/') {
      c = L'\\';
    }
  }
  return path;
}

std::vector<uint8_t> MediaSourceLoader::ReadFileBytes(
    const std::wstring& path) {
  std::ifstream in(std::filesystem::path(path), std::ios::binary);
  if (!in) {
    MediaException::Throw("notFound", "File not found.");
  }
  return std::vector<uint8_t>(std::istreambuf_iterator<char>(in),
                              std::istreambuf_iterator<char>());
}

std::vector<uint8_t> MediaSourceLoader::ReadFilePrefix(const std::wstring& path,
                                                       size_t count) {
  std::ifstream in(std::filesystem::path(path), std::ios::binary);
  if (!in) {
    MediaException::Throw("notFound", "File not found.");
  }
  std::vector<uint8_t> buffer(count);
  in.read(reinterpret_cast<char*>(buffer.data()),
          static_cast<std::streamsize>(count));
  buffer.resize(
      static_cast<size_t>((std::max<std::streamsize>)(0, in.gcount())));
  return buffer;
}

std::vector<uint8_t> MediaSourceLoader::LoadBytes(
    const MediaSourceMessage& source, const std::wstring& assets_dir) {
  switch (source.kind()) {
    case SourceKindMessage::kFile: {
      if (!source.uri()) {
        MediaException::Throw("notFound", "Missing path.");
      }
      return ReadFileBytes(UtfConvert::Utf8ToWide(*source.uri()));
    }
    case SourceKindMessage::kBytes: {
      if (!source.bytes()) {
        MediaException::Throw("notFound", "Missing byte payload.");
      }
      return *source.bytes();
    }
    case SourceKindMessage::kAsset: {
      if (!source.uri()) {
        MediaException::Throw("notFound", "Missing asset key.");
      }
      return ReadFileBytes(AssetFullPath(assets_dir, *source.uri()));
    }
  }
  MediaException::Throw("unsupported", "Unknown source kind.");
}

std::vector<uint8_t> MediaSourceLoader::LoadPrefix(
    const MediaSourceMessage& source, const std::wstring& assets_dir,
    size_t count) {
  switch (source.kind()) {
    case SourceKindMessage::kFile: {
      if (!source.uri()) {
        MediaException::Throw("notFound", "Missing path.");
      }
      return ReadFilePrefix(UtfConvert::Utf8ToWide(*source.uri()), count);
    }
    case SourceKindMessage::kBytes: {
      if (!source.bytes()) {
        MediaException::Throw("notFound", "Missing byte payload.");
      }
      const auto& data = *source.bytes();
      const size_t n = (std::min)(count, data.size());
      return std::vector<uint8_t>(
          data.begin(), data.begin() + static_cast<std::ptrdiff_t>(n));
    }
    case SourceKindMessage::kAsset: {
      if (!source.uri()) {
        MediaException::Throw("notFound", "Missing asset key.");
      }
      return ReadFilePrefix(AssetFullPath(assets_dir, *source.uri()), count);
    }
  }
  MediaException::Throw("unsupported", "Unknown source kind.");
}

}  // namespace xue_hua_media_info_windows
