#ifndef XUE_HUA_MEDIA_INFO_WINDOWS_HANDLER_IMAGE_METADATA_READER_H_
#define XUE_HUA_MEDIA_INFO_WINDOWS_HANDLER_IMAGE_METADATA_READER_H_

#include <cstdint>
#include <vector>

#include "../messages.g.h"

namespace xue_hua_media_info_windows {

class ImageMetadataReader {
 public:
  static ImageMetadataMessage Read(const std::vector<uint8_t>& data);
};

}  // namespace xue_hua_media_info_windows

#endif  // XUE_HUA_MEDIA_INFO_WINDOWS_HANDLER_IMAGE_METADATA_READER_H_
