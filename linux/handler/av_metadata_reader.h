#ifndef XUE_HUA_MEDIA_INFO_LINUX_HANDLER_AV_METADATA_READER_H_
#define XUE_HUA_MEDIA_INFO_LINUX_HANDLER_AV_METADATA_READER_H_

#include <string>

#include "../messages.g.h"

namespace xue_hua_media_info_linux {

class AvMetadataReader {
 public:
  static XhmiMessagesMediaMetadataMessage* Discover(const std::string& path);
};

}  // namespace xue_hua_media_info_linux

#endif  // XUE_HUA_MEDIA_INFO_LINUX_HANDLER_AV_METADATA_READER_H_
