#include "motion_photo_parser.h"

#include <cstddef>
#include <cstring>
#include <string>

namespace xue_hua_media_info_windows {
namespace {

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

std::optional<int64_t> OffsetFromXmpLength(const std::string& xmp,
                                           size_t data_size,
                                           const char* pattern) {
  const auto pos = xmp.find(pattern);
  if (pos == std::string::npos) {
    return std::nullopt;
  }
  size_t i = pos + std::strlen(pattern);
  while (i < xmp.size() && (xmp[i] == '"' || xmp[i] == '>' || xmp[i] == '=' ||
                            xmp[i] == ' ' || xmp[i] == '\t')) {
    ++i;
  }
  size_t start = i;
  while (i < xmp.size() && xmp[i] >= '0' && xmp[i] <= '9') {
    ++i;
  }
  if (i == start) {
    return std::nullopt;
  }
  try {
    const int from_end = std::stoi(xmp.substr(start, i - start));
    const int64_t off = static_cast<int64_t>(data_size) - from_end;
    if (off > 0 && off < static_cast<int64_t>(data_size)) {
      return off;
    }
  } catch (...) {
  }
  return std::nullopt;
}

}  // namespace

std::optional<int64_t> MotionPhotoParser::Offset(
    const std::vector<uint8_t>& data) {
  const int32_t xmp_start = FindAscii(data, "<x:xmpmeta", 0);
  if (xmp_start < 0) {
    return std::nullopt;
  }
  const int32_t xmp_end =
      FindAscii(data, "</x:xmpmeta>", static_cast<size_t>(xmp_start));
  if (xmp_end < 0) {
    return std::nullopt;
  }
  const std::string xmp(
      data.begin() + xmp_start,
      data.begin() + xmp_end + static_cast<int32_t>(std::strlen("</x:xmpmeta>")));
  if (auto off =
          OffsetFromXmpLength(xmp, data.size(), "GCamera:MicroVideoOffset")) {
    return off;
  }
  if (auto off = OffsetFromXmpLength(xmp, data.size(), "MicroVideoOffset")) {
    return off;
  }
  if (auto off =
          OffsetFromXmpLength(xmp, data.size(), "GCamera:MotionPhotoOffset")) {
    return off;
  }
  if (auto off = OffsetFromXmpLength(xmp, data.size(), "MotionPhotoOffset")) {
    return off;
  }
  const bool is_motion = xmp.find("MotionPhoto") != std::string::npos ||
                         xmp.find("MicroVideo") != std::string::npos;
  if (!is_motion) {
    return std::nullopt;
  }
  std::optional<int64_t> last;
  size_t search = 0;
  while (true) {
    const auto pos = xmp.find("Item:Length", search);
    if (pos == std::string::npos) {
      break;
    }
    last = OffsetFromXmpLength(xmp.substr(pos), data.size(), "Item:Length");
    search = pos + 11;
  }
  return last;
}

}  // namespace xue_hua_media_info_windows
