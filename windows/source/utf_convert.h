#ifndef XUE_HUA_MEDIA_INFO_WINDOWS_SOURCE_UTF_CONVERT_H_
#define XUE_HUA_MEDIA_INFO_WINDOWS_SOURCE_UTF_CONVERT_H_

#include <string>

namespace xue_hua_media_info_windows {

class UtfConvert {
 public:
  static std::string WideToUtf8(const std::wstring& wide);
  static std::wstring Utf8ToWide(const std::string& utf8);
};

}  // namespace xue_hua_media_info_windows

#endif  // XUE_HUA_MEDIA_INFO_WINDOWS_SOURCE_UTF_CONVERT_H_
