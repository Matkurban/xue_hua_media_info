#ifndef XUE_HUA_MEDIA_INFO_LINUX_HANDLER_IMAGE_METADATA_READER_H_
#define XUE_HUA_MEDIA_INFO_LINUX_HANDLER_IMAGE_METADATA_READER_H_

#include <cstdint>
#include <vector>

#include "../messages.g.h"

namespace xue_hua_media_info_linux {

class ImageMetadataReader {
 public:
  static XhmiMessagesImageMetadataMessage* Read(
      const std::vector<uint8_t>& data);
};

}  // namespace xue_hua_media_info_linux

#endif  // XUE_HUA_MEDIA_INFO_LINUX_HANDLER_IMAGE_METADATA_READER_H_
