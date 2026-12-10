#ifndef XUE_HUA_MEDIA_INFO_WINDOWS_MODELS_TIFF_ENTRY_H_
#define XUE_HUA_MEDIA_INFO_WINDOWS_MODELS_TIFF_ENTRY_H_

#include <cstdint>

namespace xue_hua_media_info_windows {

struct TiffEntry {
  uint16_t type = 0;
  uint32_t count = 0;
  const uint8_t* value = nullptr;
};

}  // namespace xue_hua_media_info_windows

#endif  // XUE_HUA_MEDIA_INFO_WINDOWS_MODELS_TIFF_ENTRY_H_
