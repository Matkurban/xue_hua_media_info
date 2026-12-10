#ifndef XUE_HUA_MEDIA_INFO_WINDOWS_PARSER_JPEG_EXIF_PARSER_H_
#define XUE_HUA_MEDIA_INFO_WINDOWS_PARSER_JPEG_EXIF_PARSER_H_

#include <cstdint>
#include <vector>

#include "../models/image_fields.h"

namespace xue_hua_media_info_windows {

class JpegExifParser {
 public:
  static void Parse(const std::vector<uint8_t>& data, ImageFields* out);
};

}  // namespace xue_hua_media_info_windows

#endif  // XUE_HUA_MEDIA_INFO_WINDOWS_PARSER_JPEG_EXIF_PARSER_H_
