#ifndef XUE_HUA_MEDIA_INFO_WINDOWS_PARSER_MOTION_PHOTO_PARSER_H_
#define XUE_HUA_MEDIA_INFO_WINDOWS_PARSER_MOTION_PHOTO_PARSER_H_

#include <cstdint>
#include <optional>
#include <vector>

namespace xue_hua_media_info_windows {

class MotionPhotoParser {
 public:
  static std::optional<int64_t> Offset(const std::vector<uint8_t>& data);
};

}  // namespace xue_hua_media_info_windows

#endif  // XUE_HUA_MEDIA_INFO_WINDOWS_PARSER_MOTION_PHOTO_PARSER_H_
