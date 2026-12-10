#ifndef XUE_HUA_MEDIA_INFO_LINUX_PARSER_JPEG_EXIF_PARSER_H_
#define XUE_HUA_MEDIA_INFO_LINUX_PARSER_JPEG_EXIF_PARSER_H_

#include <cstdint>
#include <vector>

#include "../models/image_fields.h"

namespace xue_hua_media_info_linux {

class JpegExifParser {
 public:
  static void Parse(const std::vector<uint8_t>& data, ImageFields* out);
};

}  // namespace xue_hua_media_info_linux

#endif  // XUE_HUA_MEDIA_INFO_LINUX_PARSER_JPEG_EXIF_PARSER_H_
