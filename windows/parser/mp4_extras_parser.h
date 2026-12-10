#ifndef XUE_HUA_MEDIA_INFO_WINDOWS_PARSER_MP4_EXTRAS_PARSER_H_
#define XUE_HUA_MEDIA_INFO_WINDOWS_PARSER_MP4_EXTRAS_PARSER_H_

#include <cstddef>
#include <cstdint>
#include <string>

#include "../models/av_extras.h"

namespace xue_hua_media_info_windows {

class Mp4ExtrasParser {
 public:
  static AvExtras Parse(const uint8_t* data, size_t size);
  static AvExtras ParseFromPath(const std::wstring& path);
};

}  // namespace xue_hua_media_info_windows

#endif  // XUE_HUA_MEDIA_INFO_WINDOWS_PARSER_MP4_EXTRAS_PARSER_H_
