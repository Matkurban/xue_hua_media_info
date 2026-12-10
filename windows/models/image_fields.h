#ifndef XUE_HUA_MEDIA_INFO_WINDOWS_MODELS_IMAGE_FIELDS_H_
#define XUE_HUA_MEDIA_INFO_WINDOWS_MODELS_IMAGE_FIELDS_H_

#include <cstdint>
#include <optional>
#include <string>
#include <utility>
#include <vector>

namespace xue_hua_media_info_windows {

struct ImageFields {
  std::optional<std::string> make;
  std::optional<std::string> model;
  std::optional<std::string> software;
  std::optional<int64_t> width;
  std::optional<int64_t> height;
  std::optional<int64_t> orientation;
  std::optional<std::string> date_original;
  std::optional<std::string> date_digitized;
  std::optional<std::string> date_modified;
  std::optional<double> lat;
  std::optional<double> lng;
  std::optional<double> alt;
  bool has_motion_photo = false;
  std::vector<std::pair<std::string, std::string>> png_text;
};

}  // namespace xue_hua_media_info_windows

#endif  // XUE_HUA_MEDIA_INFO_WINDOWS_MODELS_IMAGE_FIELDS_H_
