#ifndef XUE_HUA_MEDIA_INFO_WINDOWS_MODELS_AV_EXTRAS_H_
#define XUE_HUA_MEDIA_INFO_WINDOWS_MODELS_AV_EXTRAS_H_

#include <cstdint>
#include <optional>
#include <string>

namespace xue_hua_media_info_windows {

struct AvExtras {
  std::optional<std::string> make;
  std::optional<std::string> model;
  std::optional<double> lat;
  std::optional<double> lng;
  std::optional<double> alt;
  std::optional<int64_t> rotation;
};

}  // namespace xue_hua_media_info_windows

#endif  // XUE_HUA_MEDIA_INFO_WINDOWS_MODELS_AV_EXTRAS_H_
