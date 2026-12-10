#ifndef XUE_HUA_MEDIA_INFO_WINDOWS_HANDLER_AV_METADATA_READER_H_
#define XUE_HUA_MEDIA_INFO_WINDOWS_HANDLER_AV_METADATA_READER_H_

#include <cstdint>
#include <string>
#include <vector>

#include "../messages.g.h"

namespace xue_hua_media_info_windows {

class AvMetadataReader {
 public:
  static MediaMetadataMessage Read(const MediaSourceMessage& source,
                                   const std::wstring& assets_dir);
  static MediaMetadataMessage ReadFromFile(const std::wstring& path);
  static MediaMetadataMessage ReadFromMemory(const std::vector<uint8_t>& data);
};

}  // namespace xue_hua_media_info_windows

#endif  // XUE_HUA_MEDIA_INFO_WINDOWS_HANDLER_AV_METADATA_READER_H_
