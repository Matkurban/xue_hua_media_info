#include "png_parser.h"

#include <cstddef>
#include <string>

namespace xue_hua_media_info_windows {
namespace {

uint32_t Be32(const uint8_t* p) {
  return (uint32_t(p[0]) << 24) | (uint32_t(p[1]) << 16) |
         (uint32_t(p[2]) << 8) | uint32_t(p[3]);
}

}  // namespace

void PngParser::Parse(const std::vector<uint8_t>& data, ImageFields* out) {
  if (data.size() < 8 || data[0] != 0x89 || data[1] != 0x50) {
    return;
  }
  size_t offset = 8;
  while (offset + 12 <= data.size()) {
    const uint32_t length = Be32(data.data() + offset);
    if (length > data.size() - offset - 12) {
      break;
    }
    const std::string type(
        reinterpret_cast<const char*>(data.data() + offset + 4), 4);
    if (type == "IHDR" && length >= 8) {
      out->width = Be32(data.data() + offset + 8);
      out->height = Be32(data.data() + offset + 12);
    } else if (type == "tEXt") {
      const uint8_t* payload = data.data() + offset + 8;
      size_t split = 0;
      while (split < length && payload[split] != 0) {
        ++split;
      }
      if (split > 0 && split < length) {
        out->png_text.emplace_back(
            std::string(reinterpret_cast<const char*>(payload), split),
            std::string(reinterpret_cast<const char*>(payload + split + 1),
                        length - split - 1));
      }
    }
    if (type == "IEND") {
      break;
    }
    offset += 12 + length;
  }
}

}  // namespace xue_hua_media_info_windows
