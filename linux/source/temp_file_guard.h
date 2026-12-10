#ifndef XUE_HUA_MEDIA_INFO_LINUX_SOURCE_TEMP_FILE_GUARD_H_
#define XUE_HUA_MEDIA_INFO_LINUX_SOURCE_TEMP_FILE_GUARD_H_

#include <glib/gstdio.h>

#include <string>
#include <utility>

namespace xue_hua_media_info_linux {

class TempFileGuard {
 public:
  TempFileGuard() = default;
  explicit TempFileGuard(std::string path, bool owned = true)
      : path_(std::move(path)), owned_(owned) {}

  TempFileGuard(const TempFileGuard&) = delete;
  TempFileGuard& operator=(const TempFileGuard&) = delete;

  TempFileGuard(TempFileGuard&& other) noexcept
      : path_(std::move(other.path_)), owned_(other.owned_) {
    other.owned_ = false;
  }

  TempFileGuard& operator=(TempFileGuard&& other) noexcept {
    if (this != &other) {
      Reset();
      path_ = std::move(other.path_);
      owned_ = other.owned_;
      other.owned_ = false;
    }
    return *this;
  }

  ~TempFileGuard() { Reset(); }

  const std::string& path() const { return path_; }

  void Reset() {
    if (owned_ && !path_.empty()) {
      g_unlink(path_.c_str());
    }
    owned_ = false;
    path_.clear();
  }

  std::string Release() {
    owned_ = false;
    return std::move(path_);
  }

 private:
  std::string path_;
  bool owned_ = false;
};

}  // namespace xue_hua_media_info_linux

#endif  // XUE_HUA_MEDIA_INFO_LINUX_SOURCE_TEMP_FILE_GUARD_H_
