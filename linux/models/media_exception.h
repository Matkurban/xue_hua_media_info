#ifndef XUE_HUA_MEDIA_INFO_LINUX_MODELS_MEDIA_EXCEPTION_H_
#define XUE_HUA_MEDIA_INFO_LINUX_MODELS_MEDIA_EXCEPTION_H_

#include <stdexcept>
#include <string>
#include <utility>

namespace xue_hua_media_info_linux {

class MediaException : public std::runtime_error {
 public:
  MediaException(std::string code, std::string message)
      : std::runtime_error(std::move(message)), code_(std::move(code)) {}

  const std::string& code() const { return code_; }

  [[noreturn]] static void Throw(const char* code, const std::string& message) {
    throw MediaException(code, message);
  }

 private:
  std::string code_;
};

}  // namespace xue_hua_media_info_linux

#endif  // XUE_HUA_MEDIA_INFO_LINUX_MODELS_MEDIA_EXCEPTION_H_
