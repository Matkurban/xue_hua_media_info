#include "media_kind_sniffer.h"

#include <cctype>
#include <cstring>
#include <string>

#include "../models/media_exception.h"

namespace xue_hua_media_info_linux {
namespace {

bool EndsWith(const std::string& value, const char* suffix) {
  const size_t n = std::strlen(suffix);
  return value.size() >= n &&
         value.compare(value.size() - n, n, suffix) == 0;
}

int32_t FindAscii(const std::vector<uint8_t>& data, const char* needle,
                  size_t from) {
  const size_t n = std::strlen(needle);
  if (n == 0 || data.size() < n) {
    return -1;
  }
  for (size_t i = from; i + n <= data.size(); ++i) {
    if (std::memcmp(data.data() + i, needle, n) == 0) {
      return static_cast<int32_t>(i);
    }
  }
  return -1;
}

}  // namespace

XhmiMessagesMediaKindMessage MediaKindSniffer::Sniff(
    const std::vector<uint8_t>& prefix, const char* uri) {
  std::string lower = uri ? uri : "";
  for (char& c : lower) {
    c = static_cast<char>(std::tolower(static_cast<unsigned char>(c)));
  }
  if (EndsWith(lower, ".raf") || EndsWith(lower, ".cr3") ||
      EndsWith(lower, ".iiq")) {
    MediaException::Throw("unsupportedFormat",
                          "RAW formats are not supported.");
  }
  if (prefix.size() >= 15 &&
      std::memcmp(prefix.data(), "FUJIFILMCCD-RAW", 15) == 0) {
    MediaException::Throw("unsupportedFormat",
                          "Fujifilm RAF is not supported.");
  }
  if (prefix.size() >= 3 && prefix[0] == 0xFF && prefix[1] == 0xD8) {
    return XUE_HUA_MEDIA_INFO_MEDIA_KIND_MESSAGE_IMAGE;
  }
  if (prefix.size() >= 8 && prefix[0] == 0x89 && prefix[1] == 0x50 &&
      prefix[2] == 0x4E && prefix[3] == 0x47) {
    return XUE_HUA_MEDIA_INFO_MEDIA_KIND_MESSAGE_IMAGE;
  }
  if (prefix.size() >= 4 &&
      ((prefix[0] == 0x49 && prefix[1] == 0x49) ||
       (prefix[0] == 0x4D && prefix[1] == 0x4D))) {
    if (FindAscii(prefix, "IIQ", 0) >= 0) {
      MediaException::Throw("unsupportedFormat",
                            "Phase One IIQ is not supported.");
    }
    MediaException::Throw("unsupportedFormat",
                          "TIFF is not supported on Linux.");
  }
  if (prefix.size() >= 12 && std::memcmp(prefix.data() + 4, "ftyp", 4) == 0) {
    const std::string brand(reinterpret_cast<const char*>(prefix.data() + 8),
                            4);
    if (brand.rfind("crx", 0) == 0) {
      MediaException::Throw("unsupportedFormat",
                            "Canon CR3 is not supported.");
    }
    if (brand == "heic" || brand == "heif" || brand == "mif1" ||
        brand == "msf1" || brand == "avif" || brand == "avis") {
      MediaException::Throw("unsupportedFormat",
                            "HEIC/HEIF is not supported on Linux.");
    }
    return XUE_HUA_MEDIA_INFO_MEDIA_KIND_MESSAGE_VIDEO;
  }
  if (prefix.size() >= 4 && prefix[0] == 0x1A && prefix[1] == 0x45 &&
      prefix[2] == 0xDF && prefix[3] == 0xA3) {
    return XUE_HUA_MEDIA_INFO_MEDIA_KIND_MESSAGE_VIDEO;
  }
  if (prefix.size() >= 12 && std::memcmp(prefix.data(), "RIFF", 4) == 0 &&
      std::memcmp(prefix.data() + 8, "WAVE", 4) == 0) {
    return XUE_HUA_MEDIA_INFO_MEDIA_KIND_MESSAGE_AUDIO;
  }
  if (prefix.size() >= 3 &&
      ((prefix[0] == 'I' && prefix[1] == 'D' && prefix[2] == '3') ||
       (prefix[0] == 0xFF && (prefix[1] & 0xE0) == 0xE0))) {
    return XUE_HUA_MEDIA_INFO_MEDIA_KIND_MESSAGE_AUDIO;
  }
  if (EndsWith(lower, ".m4a") || EndsWith(lower, ".aac") ||
      EndsWith(lower, ".mp3") || EndsWith(lower, ".wav") ||
      EndsWith(lower, ".flac") || EndsWith(lower, ".ogg")) {
    return XUE_HUA_MEDIA_INFO_MEDIA_KIND_MESSAGE_AUDIO;
  }
  MediaException::Throw("unsupportedFormat", "Unrecognized media header.");
}

}  // namespace xue_hua_media_info_linux
