#include "media_source_loader.h"

#include <glib.h>
#include <glib/gstdio.h>
#include <unistd.h>

#include <algorithm>
#include <cerrno>
#include <cstring>
#include <fstream>
#include <iterator>

#include "../models/media_exception.h"

namespace xue_hua_media_info_linux {
namespace {

std::vector<uint8_t> ReadPath(const std::string& path) {
  std::ifstream in(path, std::ios::binary);
  if (!in) {
    MediaException::Throw("notFound", "File not found: " + path);
  }
  return std::vector<uint8_t>(std::istreambuf_iterator<char>(in),
                              std::istreambuf_iterator<char>());
}

std::vector<uint8_t> ReadPathPrefix(const std::string& path, size_t count) {
  std::ifstream in(path, std::ios::binary);
  if (!in) {
    MediaException::Throw("notFound", "File not found: " + path);
  }
  std::vector<uint8_t> buffer(count);
  in.read(reinterpret_cast<char*>(buffer.data()),
          static_cast<std::streamsize>(count));
  buffer.resize(
      static_cast<size_t>(std::max<std::streamsize>(0, in.gcount())));
  return buffer;
}

bool WriteAll(int fd, const uint8_t* data, size_t size) {
  size_t total = 0;
  while (total < size) {
    const ssize_t written = write(fd, data + total, size - total);
    if (written < 0) {
      if (errno == EINTR) {
        continue;
      }
      return false;
    }
    if (written == 0) {
      return false;
    }
    total += static_cast<size_t>(written);
  }
  return true;
}

}  // namespace

std::string MediaSourceLoader::AssetPath(const char* key) {
  g_autofree gchar* exe_path = g_file_read_link("/proc/self/exe", nullptr);
  g_autofree gchar* dir =
      g_path_get_dirname(exe_path != nullptr ? exe_path : ".");
  g_autofree gchar* asset =
      g_build_filename(dir, "data", "flutter_assets", key, nullptr);
  return asset;
}

std::vector<uint8_t> MediaSourceLoader::LoadPrefix(
    XhmiMessagesMediaSourceMessage* source, size_t count) {
  switch (xhmi_messages_media_source_message_get_kind(source)) {
    case XUE_HUA_MEDIA_INFO_SOURCE_KIND_MESSAGE_FILE: {
      const gchar* uri = xhmi_messages_media_source_message_get_uri(source);
      if (uri == nullptr) {
        MediaException::Throw("notFound", "Missing path.");
      }
      return ReadPathPrefix(uri, count);
    }
    case XUE_HUA_MEDIA_INFO_SOURCE_KIND_MESSAGE_BYTES: {
      size_t length = 0;
      const uint8_t* bytes =
          xhmi_messages_media_source_message_get_bytes(source, &length);
      if (bytes == nullptr) {
        MediaException::Throw("notFound", "Missing byte payload.");
      }
      const size_t n = std::min(count, length);
      return std::vector<uint8_t>(bytes, bytes + n);
    }
    case XUE_HUA_MEDIA_INFO_SOURCE_KIND_MESSAGE_ASSET: {
      const gchar* uri = xhmi_messages_media_source_message_get_uri(source);
      if (uri == nullptr) {
        MediaException::Throw("notFound", "Missing asset key.");
      }
      return ReadPathPrefix(AssetPath(uri), count);
    }
  }
  MediaException::Throw("unsupported", "Unknown source kind.");
}

std::vector<uint8_t> MediaSourceLoader::LoadBytes(
    XhmiMessagesMediaSourceMessage* source) {
  switch (xhmi_messages_media_source_message_get_kind(source)) {
    case XUE_HUA_MEDIA_INFO_SOURCE_KIND_MESSAGE_FILE: {
      const gchar* uri = xhmi_messages_media_source_message_get_uri(source);
      if (uri == nullptr) {
        MediaException::Throw("notFound", "Missing path.");
      }
      return ReadPath(uri);
    }
    case XUE_HUA_MEDIA_INFO_SOURCE_KIND_MESSAGE_BYTES: {
      size_t length = 0;
      const uint8_t* bytes =
          xhmi_messages_media_source_message_get_bytes(source, &length);
      if (bytes == nullptr) {
        MediaException::Throw("notFound", "Missing byte payload.");
      }
      return std::vector<uint8_t>(bytes, bytes + length);
    }
    case XUE_HUA_MEDIA_INFO_SOURCE_KIND_MESSAGE_ASSET: {
      const gchar* uri = xhmi_messages_media_source_message_get_uri(source);
      if (uri == nullptr) {
        MediaException::Throw("notFound", "Missing asset key.");
      }
      return ReadPath(AssetPath(uri));
    }
  }
  MediaException::Throw("unsupported", "Unknown source kind.");
}

TempFileGuard MediaSourceLoader::ResolveFilePath(
    XhmiMessagesMediaSourceMessage* source, const std::vector<uint8_t>& data) {
  switch (xhmi_messages_media_source_message_get_kind(source)) {
    case XUE_HUA_MEDIA_INFO_SOURCE_KIND_MESSAGE_FILE: {
      const gchar* uri = xhmi_messages_media_source_message_get_uri(source);
      if (uri == nullptr) {
        MediaException::Throw("notFound", "Missing path.");
      }
      return TempFileGuard(uri, false);
    }
    case XUE_HUA_MEDIA_INFO_SOURCE_KIND_MESSAGE_ASSET: {
      const gchar* uri = xhmi_messages_media_source_message_get_uri(source);
      if (uri == nullptr) {
        MediaException::Throw("notFound", "Missing asset key.");
      }
      return TempFileGuard(AssetPath(uri), false);
    }
    case XUE_HUA_MEDIA_INFO_SOURCE_KIND_MESSAGE_BYTES: {
      const char* tmpl = "xhmiXXXXXX.mp4";
      if (data.size() >= 12 && std::memcmp(data.data(), "RIFF", 4) == 0 &&
          std::memcmp(data.data() + 8, "WAVE", 4) == 0) {
        tmpl = "xhmiXXXXXX.wav";
      } else if (data.size() >= 3 && data[0] == 0xFF && data[1] == 0xD8) {
        tmpl = "xhmiXXXXXX.jpg";
      } else if (data.size() >= 4 && data[0] == 0x1A && data[1] == 0x45) {
        tmpl = "xhmiXXXXXX.mkv";
      } else if (data.size() >= 3 && data[0] == 'I' && data[1] == 'D' &&
                 data[2] == '3') {
        tmpl = "xhmiXXXXXX.mp3";
      } else if (data.size() >= 12 &&
                 std::memcmp(data.data() + 4, "ftyp", 4) == 0) {
        tmpl = "xhmiXXXXXX.mp4";
      }
      g_autofree gchar* path = nullptr;
      const gint fd = g_file_open_tmp(tmpl, &path, nullptr);
      if (fd < 0 || path == nullptr) {
        if (fd >= 0) {
          close(fd);
        }
        MediaException::Throw("io", "Unable to create a temporary file.");
      }
      TempFileGuard guard(path, true);
      const bool ok = WriteAll(fd, data.data(), data.size());
      close(fd);
      if (!ok) {
        MediaException::Throw("io", "Unable to write a temporary file.");
      }
      return guard;
    }
  }
  MediaException::Throw("unsupported", "Unknown source kind.");
}

}  // namespace xue_hua_media_info_linux
