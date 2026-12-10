#ifndef XUE_HUA_MEDIA_INFO_LINUX_SOURCE_MEDIA_SOURCE_LOADER_H_
#define XUE_HUA_MEDIA_INFO_LINUX_SOURCE_MEDIA_SOURCE_LOADER_H_

#include <cstddef>
#include <cstdint>
#include <string>
#include <vector>

#include "../messages.g.h"
#include "temp_file_guard.h"

namespace xue_hua_media_info_linux {

class MediaSourceLoader {
 public:
  static constexpr size_t kHeaderBytes = 256;

  static std::string AssetPath(const char* key);
  static std::vector<uint8_t> LoadPrefix(XhmiMessagesMediaSourceMessage* source,
                                         size_t count = kHeaderBytes);
  static std::vector<uint8_t> LoadBytes(XhmiMessagesMediaSourceMessage* source);
  static TempFileGuard ResolveFilePath(XhmiMessagesMediaSourceMessage* source,
                                       const std::vector<uint8_t>& data);
};

}  // namespace xue_hua_media_info_linux

#endif  // XUE_HUA_MEDIA_INFO_LINUX_SOURCE_MEDIA_SOURCE_LOADER_H_
