#ifndef XUE_HUA_MEDIA_INFO_WINDOWS_SOURCE_MEDIA_SOURCE_LOADER_H_
#define XUE_HUA_MEDIA_INFO_WINDOWS_SOURCE_MEDIA_SOURCE_LOADER_H_

#include <cstddef>
#include <cstdint>
#include <string>
#include <vector>

#include "../messages.g.h"

namespace xue_hua_media_info_windows {

class MediaSourceLoader {
 public:
  static constexpr size_t kHeaderBytes = 256;

  static std::wstring AssetFullPath(const std::wstring& assets_dir,
                                    const std::string& uri);
  static std::vector<uint8_t> ReadFileBytes(const std::wstring& path);
  static std::vector<uint8_t> ReadFilePrefix(const std::wstring& path,
                                             size_t count);
  static std::vector<uint8_t> LoadBytes(const MediaSourceMessage& source,
                                        const std::wstring& assets_dir);
  static std::vector<uint8_t> LoadPrefix(const MediaSourceMessage& source,
                                         const std::wstring& assets_dir,
                                         size_t count = kHeaderBytes);
};

}  // namespace xue_hua_media_info_windows

#endif  // XUE_HUA_MEDIA_INFO_WINDOWS_SOURCE_MEDIA_SOURCE_LOADER_H_
